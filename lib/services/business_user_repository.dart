import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BusinessUserProfile {
  const BusinessUserProfile(this.id, this.fields);
  final String id;
  final Map<String, dynamic> fields;
  Map<String, dynamic> data() => fields;
}

class BusinessMember {
  const BusinessMember({required this.name, required this.phone});
  final String name, phone;
}

class BusinessUserRepository {
  final _users = FirebaseFirestore.instance.collection('usuarios');
  Future<BusinessUserProfile?> find(User user) async {
    final phone = user.phoneNumber;
    if (phone == null) {
      throw StateError('La sesión no tiene teléfono verificado.');
    }
    final doc = await _users
        .doc(phone)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 8));
    return doc.exists ? BusinessUserProfile(doc.id, doc.data()!) : null;
  }

  static bool hasName(Map<String, dynamic>? data) {
    final name = data?['name'];
    return name is String && name.trim().isNotEmpty;
  }

  Stream<List<BusinessMember>> watchMembers(String businessId) => _users
      .where('businessId', isEqualTo: businessId)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            BusinessMember(
              name: doc.data()['name'] as String? ?? 'Sin nombre',
              phone: doc.id,
            ),
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      );

  Future<void> addMember(
    String businessId, {
    required String phone,
    required String firstName,
    required String lastName,
  }) async {
    try {
      await _users.doc(phone).set({
        'businessId': businessId,
        'phone': phone,
        'firstName': firstName,
        'lastName': lastName,
        'name': [firstName, if (lastName.isNotEmpty) lastName].join(' '),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw StateError(
          'El teléfono ya está registrado o tu cuenta perdió el permiso para agregar usuarios.',
        );
      }
      rethrow;
    }
  }

  Future<void> saveName(User user, String name) async {
    final phone = user.phoneNumber;
    if (phone == null) throw StateError('No hay teléfono verificado.');
    final ref = _users.doc(phone);
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final current = (await transaction.get(ref)).data();
      if (current == null) {
        throw StateError(
          'Contacta al administrador para registrar tu usuario.',
        );
      }
      if (hasName(current)) return;
      transaction.update(ref, {
        'name': name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
