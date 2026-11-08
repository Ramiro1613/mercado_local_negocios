import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> businessOrderBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Las notificaciones con payload notification las presenta el sistema.
}

class OrderPushNotifications {
  OrderPushNotifications._();
  static final instance = OrderPushNotifications._();
  final pending = ValueNotifier<Map<String, String>?>(null);
  StreamSubscription<RemoteMessage>? _opened;
  Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(businessOrderBackgroundMessage);
    // La escucha Firestore produce la solicitud en primer plano, evitando duplicarla.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
    _opened = FirebaseMessaging.onMessageOpenedApp.listen(_receive);
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _receive(initial);
  }

  void _receive(RemoteMessage message) {
    final id = message.data['orderId'];
    final business = message.data['businessId'];
    if (message.data['kind'] != 'delivery_order_offer' ||
        id is! String ||
        business is! String ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(id)) {
      return;
    }
    pending.value = {'orderId': id, 'businessId': business};
  }

  void clear() => pending.value = null;
  Future<void> dispose() async {
    await _opened?.cancel();
    pending.dispose();
  }
}
