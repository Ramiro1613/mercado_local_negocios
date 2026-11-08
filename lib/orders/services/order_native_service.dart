import 'package:flutter/services.dart';

class OrderNativeService {
  static const _channel = MethodChannel('negocios/orders');
  Future<void> initialize() => _channel.invokeMethod<void>('initialize');
  Future<void> alert() => _channel.invokeMethod<void>('alert');
  Future<void> stop() => _channel.invokeMethod<void>('stop');
  Future<void> call(String phone) async {
    if (!RegExp(r'^\+?[0-9 ()-]{7,25}$').hasMatch(phone)) {
      throw StateError('El teléfono no está disponible.');
    }
    await _channel.invokeMethod<void>('call', {
      'phone': phone.replaceAll(RegExp(r'[ ()-]'), ''),
    });
  }
}
