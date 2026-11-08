import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../business/business_repository.dart';
import '../services/business_user_repository.dart';
import '../services/notification_service.dart';

enum SessionStep { loading, login, name, notifications, unlinked, home, error }

class SessionController extends ChangeNotifier {
  SessionController(
    this.auth,
    this.users,
    this.notifications,
    this.businesses,
  ) {
    _authSubscription = auth.authStateChanges().listen(
      (_) => reload(),
      onError: (Object e) {
        error = 'No se pudo recuperar la sesión.';
        step = SessionStep.error;
        notifyListeners();
      },
    );
    _tokenSubscription = notifications.refresh.listen(
      (token) {
        final uid = auth.currentUser?.uid;
        if (uid != null) unawaited(_syncRefresh(uid, token));
      },
      onError: (Object e) {
        notificationError = 'No se pudo actualizar el token de notificaciones.';
        _emit();
      },
    );
  }
  final FirebaseAuth auth;
  final BusinessUserRepository users;
  final NotificationService notifications;
  final BusinessRepository businesses;
  late final StreamSubscription<User?> _authSubscription;
  late final StreamSubscription<String> _tokenSubscription;
  SessionStep step = SessionStep.loading;
  ActiveBusiness? activeBusiness;
  String? error, notificationError;
  bool busy = false, denied = false;
  int _epoch = 0;
  bool _disposed = false;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  bool _current(int epoch) => !_disposed && epoch == _epoch;
  Future<void> reload() async {
    final epoch = ++_epoch;
    activeBusiness = null;
    error = null;
    step = SessionStep.loading;
    _emit();
    final user = auth.currentUser;
    if (user == null) {
      step = SessionStep.login;
      _emit();
      return;
    }
    try {
      final profile = await users.find(user);
      if (!_current(epoch)) return;
      final businessId = profile?.data()['businessId'];
      if (businessId is! String || businessId.isEmpty) {
        step = SessionStep.unlinked;
        _emit();
        return;
      }
      if (!BusinessUserRepository.hasName(profile?.data())) {
        step = SessionStep.name;
        _emit();
        return;
      }
      final reviewed = await notifications.reviewed(user.uid);
      if (!_current(epoch)) return;
      if (!reviewed) {
        denied = await notifications.settingsRequired();
        if (!_current(epoch)) return;
        step = SessionStep.notifications;
        _emit();
        return;
      }
      await notifications.sync(user.uid).timeout(const Duration(seconds: 15));
      if (!_current(epoch)) return;
      final business = await businesses.find(businessId);
      if (!_current(epoch)) return;
      activeBusiness = business;
      step = business == null ? SessionStep.unlinked : SessionStep.home;
    } catch (e) {
      if (!_current(epoch)) return;
      error = 'No se pudo verificar tu acceso. Revisa la conexión y que el administrador haya aplicado los permisos de Negocios.';
      step = SessionStep.error;
    }
    _emit();
  }

  Future<void> saveName(String name) async {
    final user = auth.currentUser;
    if (user == null) return;
    await users.saveName(user, name);
    await reload();
  }

  Future<void> requestNotifications() async {
    if (busy) return;
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    busy = true;
    notificationError = null;
    _emit();
    try {
      final status = await notifications.request();
      if (auth.currentUser?.uid != uid) return;
      denied = status == AuthorizationStatus.denied;
      if (!denied) await continueNotificationsInternal(uid);
    } catch (_) {
      notificationError = 'No se pudieron activar las notificaciones. Puedes reintentar o continuar si las rechazaste.';
    } finally {
      busy = false;
      _emit();
    }
  }

  Future<void> continueNotificationsInternal(String uid) async {
    await notifications.sync(uid).timeout(const Duration(seconds: 15));
    if (auth.currentUser?.uid != uid) return;
    await notifications.markReviewed(uid);
    await reload();
  }

  Future<void> continueNotifications() async {
    if (busy) return;
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    busy = true;
    notificationError = null;
    _emit();
    try {
      await continueNotificationsInternal(uid);
    } catch (_) {
      notificationError = 'No se pudo registrar el token. Verifica los permisos de Firebase y reintenta.';
    } finally {
      busy = false;
      _emit();
    }
  }

  Future<void> openSettings() async {
    try {
      await notifications.openSettings();
    } catch (_) {
      notificationError = 'No se pudieron abrir los ajustes. Revisa los permisos de la app en el sistema.';
      _emit();
    }
  }

  Future<void> resumed() async {
    if (auth.currentUser == null) return;
    if (step == SessionStep.notifications) {
      try {
        denied = await notifications.settingsRequired();
        _emit();
      } catch (_) {
        notificationError =
            'No se pudo consultar el permiso de notificaciones.';
        _emit();
      }
    } else if (step == SessionStep.home) {
      await _syncRefresh(auth.currentUser!.uid, null);
    }
  }

  Future<void> _syncRefresh(String uid, String? token) async {
    try {
      await notifications.sync(uid, token: token);
      if (auth.currentUser?.uid == uid) {
        notificationError = null;
        _emit();
      }
    } catch (_) {
      if (auth.currentUser?.uid == uid) {
        notificationError =
            'No se pudo actualizar el registro de notificaciones. Reintenta.';
        _emit();
      }
    }
  }

  Future<void> retryToken() => resumed();
  Future<void> signOut() async {
    if (busy) return;
    busy = true;
    _epoch++;
    activeBusiness = null;
    _emit();
    final uid = auth.currentUser?.uid;
    try {
      if (uid != null) {
        try {
          await notifications.remove(uid).timeout(const Duration(seconds: 8));
        } catch (_) {
          /* El cierre local no depende de permisos remotos. */
        }
        try {
          await notifications.invalidateToken().timeout(
            const Duration(seconds: 8),
          );
        } catch (_) {
          /* La sesión local siempre debe poder cerrarse. */
        }
      }
      await auth.signOut();
    } catch (_) {
      error = 'No se pudo cerrar la sesión. Reintenta.';
      step = SessionStep.error;
    } finally {
      busy = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _authSubscription.cancel();
    _tokenSubscription.cancel();
    super.dispose();
  }
}
