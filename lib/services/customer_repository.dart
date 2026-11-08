import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomerProfile {
  const CustomerProfile(this.id, this.fields);
  final String id;
  final Map<String, dynamic> fields;
  Map<String, dynamic> data() => fields;
}

class CustomerRepository {
  final _customers = FirebaseFirestore.instance.collection('clientes');

  Future<CustomerProfile?> find(User user) async {
    final phone = user.phoneNumber;
    if (phone == null) {
      throw StateError('La sesión no tiene teléfono verificado.');
    }
    final result = await _customers
        .where('phone', isEqualTo: phone)
        .limit(2)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 8));
    for (final doc in result.docs) {
      if (doc.id == user.uid) return CustomerProfile(doc.id, doc.data());
    }
    final first = result.docs.firstOrNull;
    return first == null ? null : CustomerProfile(first.id, first.data());
  }

  static bool hasName(Map<String, dynamic>? data) {
    final name = data?['name'];
    return name is String && name.trim().isNotEmpty;
  }

  Future<void> saveName(User user, String name) async {
    final existing = await find(user);
    if (hasName(existing?.data())) return;
    if (existing != null && existing.id != user.uid) {
      throw StateError('El perfil no está vinculado al UID de la sesión.');
    }
    final ref = _customers.doc(user.uid);
    if (existing == null) {
      await ref.set({
        'phone': user.phoneNumber,
        'name': name,
        'addresses': FieldValue.arrayUnion([]),
        'paymentMethods': FieldValue.arrayUnion([]),
      }, SetOptions(merge: true));
      return;
    }
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final current = (await transaction.get(ref)).data();
      if (hasName(current)) return;
      transaction.update(ref, {
        'name': name,
        if (current?['addresses'] == null) 'addresses': <Object>[],
        if (current?['paymentMethods'] == null) 'paymentMethods': <Object>[],
      });
    });
  }
}
