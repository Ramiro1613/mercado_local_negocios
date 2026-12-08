import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/catalog_photo.dart';

class ActiveBusiness {
  const ActiveBusiness({required this.id, required this.name});
  final String id, name;
}

class BusinessRepository {
  DocumentReference<Map<String, dynamic>> _business(String id) =>
      FirebaseFirestore.instance.collection('business').doc(id);

  Future<Map<String, dynamic>?> loadProfile(String id) async {
    final doc = await _business(id)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    return doc.data();
  }

  Future<ActiveBusiness?> find(String businessId) async {
    final data = await loadProfile(businessId);
    if (data == null) return null;
    return ActiveBusiness(
      id: businessId,
      name: data['name'] is String ? data['name'] as String : 'Negocio',
    );
  }

  Future<String> logoUrl(String path) =>
      FirebaseStorage.instance.ref(path).getDownloadURL();

  Future<void> saveProfile(
    String id, {
    required Map<String, dynamic> fields,
    CatalogPhoto? logo,
    required bool removeLogo,
  }) async {
    final db = FirebaseFirestore.instance;
    final doc = _business(id);
    final upload = logo == null
        ? null
        : FirebaseStorage.instance.ref('business/$id/${const Uuid().v4()}');
    if (logo != null) {
      await upload!.putData(
        logo.bytes,
        SettableMetadata(contentType: logo.contentType),
      );
    }
    final Object? previous;
    try {
      previous = await db.runTransaction((transaction) async {
        final current = await transaction.get(doc);
        if (!current.exists) {
          throw StateError('El negocio ya no está disponible.');
        }
        transaction.update(doc, {
          ...fields,
          'updatedAt': FieldValue.serverTimestamp(),
          if (upload != null || removeLogo)
            'logoPath': upload?.fullPath ?? FieldValue.delete(),
        });
        return current.data()?['logoPath'];
      });
    } catch (_) {
      if (upload != null) await _deleteLogo(upload.fullPath);
      rethrow;
    }
    if ((upload != null || removeLogo) &&
        previous is String &&
        previous.startsWith('business/$id/')) {
      await _deleteLogo(previous);
    }
  }

  Future<void> _deleteLogo(String path) async {
    try {
      await FirebaseStorage.instance.ref(path).delete();
    } on FirebaseException catch (error) {
      debugPrint('No se pudo limpiar el logotipo anterior: ${error.code}');
    }
  }
}
