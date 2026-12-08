import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/catalog_photo.dart';

typedef MenuDocument = QueryDocumentSnapshot<Map<String, dynamic>>;

class MenuRepository {
  MenuRepository(this.businessId);

  final String businessId;
  final _db = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _categories =>
      _db.collection('business_categories');
  CollectionReference<Map<String, dynamic>> get _items =>
      _db.collection('business_menu');
  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('business').doc(businessId).collection('optionGroups');

  Query<Map<String, dynamic>> get categories =>
      _categories.where('businessId', isEqualTo: businessId);
  Query<Map<String, dynamic>> get items =>
      _items.where('businessId', isEqualTo: businessId);
  Query<Map<String, dynamic>> get groups => _groups;

  Future<void> saveCategory(String? id, String name) => _save(_categories, id, {
    if (id == null) 'businessId': businessId,
    'name': name,
  });

  Future<void> saveGroup(String? id, Map<String, dynamic> values) =>
      _save(_groups, id, values);

  Future<void> _save(
    CollectionReference<Map<String, dynamic>> collection,
    String? id,
    Map<String, dynamic> values,
  ) async {
    final data = {...values, 'updatedAt': FieldValue.serverTimestamp()};
    if (id == null) {
      await collection.add({
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await collection.doc(id).update(data);
    }
  }

  Future<void> deleteCategory(String id) => _deleteUnused(
    _categories.doc(id),
    items.where('categoryId', isEqualTo: id),
    'Mueve o elimina los productos de esta categoría primero.',
  );

  Future<void> deleteGroup(String id) => _deleteUnused(
    _groups.doc(id),
    items.where('optionGroupIds', arrayContains: id),
    'Quita el grupo de los productos que lo usan primero.',
  );

  Future<void> _deleteUnused(
    DocumentReference<Map<String, dynamic>> ref,
    Query<Map<String, dynamic>> usages,
    String message,
  ) async {
    await _db.runTransaction((transaction) async {
      if (!(await transaction.get(ref)).exists) return;
      if ((await usages.limit(1).get(const GetOptions(source: Source.server)))
          .docs
          .isNotEmpty) {
        throw StateError(message);
      }
      transaction.delete(ref);
    });
  }

  Future<void> saveItem({
    required String id,
    required bool create,
    required String name,
    required String description,
    required double price,
    required String categoryId,
    required List<String> groupIds,
  }) async {
    await _db.runTransaction((transaction) async {
      final ref = _items.doc(id);
      final category = _categories.doc(categoryId);
      final categoryData = (await transaction.get(category)).data();
      if (categoryData?['businessId'] != businessId) {
        throw StateError('Selecciona una categoría de este negocio.');
      }
      final selected = _groups.doc;
      for (final groupId in groupIds) {
        if (!(await transaction.get(selected(groupId))).exists) {
          throw StateError('Un grupo de opciones ya no existe.');
        }
      }
      final now = FieldValue.serverTimestamp();
      transaction.update(category, {'updatedAt': now});
      for (final groupId in groupIds) {
        transaction.update(selected(groupId), {'updatedAt': now});
      }
      final data = {
        'name': name,
        'description': description,
        'price': price,
        'categoryId': categoryId,
        'optionGroupIds': groupIds,
        'updatedAt': now,
      };
      if (create) {
        transaction.set(ref, {
          ...data,
          'businessId': businessId,
          'createdAt': now,
        });
      } else {
        transaction.update(ref, data);
      }
    });
  }

  String newItemId() => _items.doc().id;

  Future<String> imageUrl(String path) => _storage.ref(path).getDownloadURL();

  Future<void> updatePhoto(String id, CatalogPhoto? photo) async {
    final ref = _items.doc(id);
    final upload = photo == null
        ? null
        : _storage.ref('business_menu/$id/${const Uuid().v4()}');
    if (photo != null) {
      await upload!.putData(
        photo.bytes,
        SettableMetadata(contentType: photo.contentType),
      );
    }
    final Object? previous;
    try {
      previous = await _db.runTransaction((transaction) async {
        final item = await transaction.get(ref);
        transaction.update(ref, {
          'imagePath': upload?.fullPath ?? FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return item.data()?['imagePath'];
      });
    } catch (_) {
      if (upload != null) await _deletePhoto(upload.fullPath);
      rethrow;
    }
    if (previous is String && previous.startsWith('business_menu/$id/')) {
      await _deletePhoto(previous);
    }
  }

  Future<void> deleteItem(String id) async {
    await updatePhoto(id, null);
    final ref = _items.doc(id);
    await _db.runTransaction((transaction) async {
      final item = await transaction.get(ref);
      if (item.data()?['imagePath'] != null) {
        throw StateError(
          'La foto del producto cambió. Reintenta la eliminación.',
        );
      }
      transaction.delete(ref);
    });
  }

  Future<void> _deletePhoto(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (error) {
      debugPrint('No se pudo limpiar una foto del menú: ${error.code}');
    }
  }
}
