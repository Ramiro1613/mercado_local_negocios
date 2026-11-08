import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';

class OrderFeed {
  const OrderFeed(this.orders, this.cached);
  final List<BusinessOrder> orders;
  final bool cached;
}

class OrderConflict implements Exception {
  const OrderConflict(this.message);
  final String message;
  @override
  String toString() => message;
}

class OrdersRepository {
  OrdersRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');
  Stream<OrderFeed> watch(String businessId, {bool incoming = false}) {
    Query<Map<String, dynamic>> query = _orders.where(
      'businessId',
      isEqualTo: businessId,
    );
    if (incoming) {
      query = query
          .where('status', isEqualTo: OrderStatus.pending.value)
          .where(
            'statusPayment',
            whereIn: [OrderPayment.pending, OrderPayment.paid],
          )
          .orderBy('createdAt')
          .limit(50);
    } else {
      query = query.orderBy('createdAt', descending: true).limit(100);
    }
    return query
        .snapshots(includeMetadataChanges: true)
        .map(
          (s) => OrderFeed(
            s.docs.map(BusinessOrder.fromFirestore).toList(),
            s.metadata.isFromCache,
          ),
        );
  }

  Stream<BusinessOrder?> watchOne(String id, String businessId) =>
      _orders.doc(id).snapshots().map((s) {
        if (!s.exists) return null;
        final order = BusinessOrder.fromFirestore(s);
        if (order.businessId != businessId) {
          throw const OrderConflict('Este pedido pertenece a otro negocio.');
        }
        return order;
      });
  Stream<List<OrderHistoryEntry>> history(String id) => _orders
      .doc(id)
      .collection('statusHistory')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map((d) => OrderHistoryEntry(d.data())).toList());
  Future<void> transition(
    BusinessOrder expected,
    OrderStatus target, {
    String reason = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const OrderConflict('Tu sesión venció. Inicia sesión de nuevo.');
    }
    if (needsReason(target) && reason.trim().isEmpty) {
      throw const OrderConflict('Indica el motivo para continuar.');
    }
    final ref = _orders.doc(expected.id);
    final event = ref.collection('statusHistory').doc();
    await _db.runTransaction((transaction) async {
      final profile = user.phoneNumber == null
          ? null
          : await transaction.get(
              _db.collection('usuarios').doc(user.phoneNumber),
            );
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw const OrderConflict('El pedido ya no está disponible.');
      }
      final order = BusinessOrder.fromFirestore(snapshot);
      if (profile?.data()?['businessId'] != order.businessId ||
          expected.businessId != order.businessId) {
        throw const OrderConflict('No tienes acceso a este negocio.');
      }
      if (order.status != expected.status ||
          !canBusinessTransition(
            order.status,
            target,
            paymentMethod: order.paymentMethod,
            paymentStatus: order.paymentStatus,
          )) {
        throw const OrderConflict(
          'El pedido cambió o todavía está esperando pago. Revisa su estado actual.',
        );
      }
      final actor = {
        'actorUid': user.uid,
        'actorRole': 'business',
        'createdAt': FieldValue.serverTimestamp(),
        'fromStatus': order.status.value,
        'toStatus': target.value,
        'reason': reason.trim(),
      };
      transaction.update(ref, {
        'status': target.value,
        'statusUpdatedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedByUid': user.uid,
        'updatedByRole': 'business',
        'statusReason': reason.trim(),
        'lastStatusEventId': event.id,
      });
      transaction.set(event, actor);
    });
  }
}
