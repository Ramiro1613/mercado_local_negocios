import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class CatalogPhoto {
  const CatalogPhoto(this.bytes, this.contentType);

  final Uint8List bytes;
  final String contentType;

  static Future<CatalogPhoto?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    final format = switch (file.name.toLowerCase().split('.').last) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
    final size = await file.length();
    if (format == null || size == 0 || size > 4 * 1024 * 1024) {
      throw StateError('Elige una imagen JPG, PNG o WebP de hasta 4 MB.');
    }
    return CatalogPhoto(await file.readAsBytes(), format);
  }
}
