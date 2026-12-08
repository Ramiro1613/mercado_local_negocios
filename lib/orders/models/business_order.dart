import 'package:cloud_firestore/cloud_firestore.dart';

import 'order_status.dart';

DateTime? orderDate(Object? value) => switch (value) {
  Timestamp t => t.toDate(),
  DateTime d => d,
  String s => DateTime.tryParse(s),
  _ => null,
};
String text(Object? v) => v is String ? v : '';
int cents(Object? v) => v is int
    ? v
    : throw const FormatException('Importe inválido en el pedido.');

class OrderLine {
  const OrderLine({
    required this.name,
    required this.quantity,
    required this.unitCents,
    required this.extraLabels,
    required this.instructions,
  });
  factory OrderLine.fromMap(Map<String, dynamic> d) => OrderLine(
    name: text(d['name']),
    quantity: cents(d['quantity']),
    unitCents: cents(d['unitCents']),
    extraLabels: (d['extraLabels'] as List? ?? []).whereType<String>().toList(),
    instructions: text(d['instructions']),
  );
  final String name, instructions;
  final int quantity, unitCents;
  final List<String> extraLabels;
  int get totalCents => quantity * unitCents;
  Map<String, dynamic> toMap() => {
    'name': name,
    'quantity': quantity,
    'unitCents': unitCents,
    'extraLabels': extraLabels,
    'instructions': instructions,
  };
}

class BusinessOrder {
  const BusinessOrder({
    required this.id,
    required this.businessId,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.businessName,
    required this.createdAt,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.lines,
    required this.subtotalCents,
    required this.deliveryCents,
    required this.totalCents,
    required this.address,
    required this.instructions,
    this.expiresAt,
    this.preparationMinutes,
    this.driverName = '',
    this.driverPhone = '',
    this.statusReason = '',
    this.references = '',
  });
  factory BusinessOrder.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) => BusinessOrder.fromMap(doc.id, doc.data()!);
  factory BusinessOrder.fromMap(String id, Map<String, dynamic> d) {
    final address = d['deliveryAddress'];
    return BusinessOrder(
      id: id,
      businessId: text(d['businessId']),
      customerId: text(d['customerId']),
      customerName: text(d['customerName']),
      customerPhone: text(d['customerPhone']),
      businessName: text(d['businessName']),
      createdAt: orderDate(d['createdAt']),
      status: OrderStatus.parse(d['status']),
      paymentStatus: text(d['statusPayment']),
      paymentMethod: text(d['paymentMethod']),
      lines: (d['lines'] as List? ?? [])
          .whereType<Map>()
          .map((l) => OrderLine.fromMap(Map<String, dynamic>.from(l)))
          .toList(),
      subtotalCents: cents(d['subtotalCents']),
      deliveryCents: cents(d['deliveryCents']),
      totalCents: cents(d['totalCents']),
      address: text(d['address']),
      instructions: text(d['instructions']),
      expiresAt: orderDate(d['acceptanceExpiresAt']),
      preparationMinutes: d['preparationMinutes'] is int
          ? d['preparationMinutes'] as int
          : null,
      driverName: text(d['driverName']),
      driverPhone: text(d['driverPhone']),
      statusReason: text(d['statusReason']),
      references: address is Map ? text(address['references']) : '',
    );
  }
  final String id,
      businessId,
      customerId,
      customerName,
      customerPhone,
      businessName,
      address,
      instructions,
      driverName,
      driverPhone,
      statusReason,
      references;
  final DateTime? createdAt, expiresAt;
  final int? preparationMinutes;
  final OrderStatus status;
  final String paymentStatus, paymentMethod;
  final List<OrderLine> lines;
  final int subtotalCents, deliveryCents, totalCents;
  String get number =>
      '#${id.substring(0, id.length < 8 ? id.length : 8).toUpperCase()}';
  bool get canRespond =>
      status == OrderStatus.pending &&
      OrderPayment.actionable(paymentMethod, paymentStatus);
  bool get active =>
      !status.terminal && paymentStatus != OrderPayment.cancelled;
  bool get expired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  Map<String, Object?> toMap() => {
    'businessId': businessId,
    'customerId': customerId,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'businessName': businessName,
    'createdAt': createdAt,
    'status': status.value,
    'statusPayment': paymentStatus,
    'paymentMethod': paymentMethod,
    'lines': lines.map((l) => l.toMap()).toList(),
    'subtotalCents': subtotalCents,
    'deliveryCents': deliveryCents,
    'totalCents': totalCents,
    'address': address,
    'instructions': instructions,
    'acceptanceExpiresAt': expiresAt,
    'statusReason': statusReason,
    'driverName': driverName,
    'driverPhone': driverPhone,
  };
}

class OrderHistoryEntry {
  OrderHistoryEntry(Map<String, dynamic> d)
    : status = OrderStatus.parse(d['toStatus']),
      date = orderDate(d['createdAt']),
      uid = text(d['actorUid']),
      role = text(d['actorRole']),
      reason = text(d['reason']);
  final OrderStatus status;
  final DateTime? date;
  final String uid, role, reason;
}
