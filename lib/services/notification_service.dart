import 'package:firebase_auth/firebase_auth.dart';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class NotificationService {
  String _phone(String uid) {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.uid != uid || user?.phoneNumber == null) {
      throw StateError('La sesión cambió.');
    }
    return user!.phoneNumber!;
  }

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final _settings = const MethodChannel('negocios/settings');
  Future<bool> reviewed(String uid) async =>
      (await SharedPreferences.getInstance()).getBool(
        'business.notifications.$uid',
      ) ??
      false;
  Future<void> markReviewed(String uid) async {
    await (await SharedPreferences.getInstance()).setBool(
      'business.notifications.$uid',
      true,
    );
  }

  Future<AuthorizationStatus> status() async =>
      (await _messaging.getNotificationSettings()).authorizationStatus;
  Future<bool> settingsRequired() async {
    if (await status() != AuthorizationStatus.denied) return false;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return (await SharedPreferences.getInstance()).getBool(
            'business.notifications.requested',
          ) ??
          false;
    }
    return true;
  }

  Future<AuthorizationStatus> request() async {
    await (await SharedPreferences.getInstance()).setBool(
      'business.notifications.requested',
      true,
    );
    return (await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    )).authorizationStatus;
  }

  Future<void> openSettings() async {
    if (kIsWeb) {
      throw StateError('Abre los permisos de este sitio desde el navegador.');
    }
    await _settings.invokeMethod<void>('openNotificationSettings');
  }

  Future<String> _deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('business.installation');
    if (id == null) {
      id = const Uuid().v4();
      await prefs.setString('business.installation', id);
    }
    return 'business_$id';
  }

  Future<void> sync(String uid, {String? token}) async {
    final permission = await status();
    if (permission != AuthorizationStatus.authorized &&
        permission != AuthorizationStatus.provisional) {
      return;
    }
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      if (await _messaging.getAPNSToken() == null) {
        throw StateError(
          'El token APNs aún no está disponible. Reintenta en unos segundos.',
        );
      }
    }
    // Conserva el token FCM compatible con los emisores actuales.
    // ignore: deprecated_member_use
    final value = token ?? await _messaging.getToken();
    if (value == null) {
      throw StateError('No se pudo obtener el token de notificaciones.');
    }
    final db = FirebaseFirestore.instance;
    final deviceId = await _deviceId();
    await db.runTransaction((tx) async {
      final device = db
          .collection('usuarios')
          .doc(_phone(uid))
          .collection('devices')
          .doc(deviceId);
      tx.set(device, {
        'app': 'business',
        'token': value,
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ignore: deprecated_member_use
  Future<void> invalidateToken() => _messaging.deleteToken();
  // ignore: deprecated_member_use
  Stream<String> get refresh => _messaging.onTokenRefresh;
  Future<void> remove(String uid) async {
    await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(_phone(uid))
        .collection('devices')
        .doc(await _deviceId())
        .delete();
  }
}
