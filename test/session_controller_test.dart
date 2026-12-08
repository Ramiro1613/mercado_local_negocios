import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_ml/auth/session_controller.dart';
import 'package:negocios_ml/business/business_repository.dart';
import 'package:negocios_ml/services/business_user_repository.dart';
import 'package:negocios_ml/services/notification_service.dart';

class TestUser implements User {
  @override
  String get uid => 'owner';
  @override
  String? get phoneNumber => '+525512345678';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestAuth implements FirebaseAuth {
  TestAuth(this.user);
  User? user;
  final events = StreamController<User?>.broadcast();
  @override
  User? get currentUser => user;
  @override
  Stream<User?> authStateChanges() => events.stream;
  @override
  Future<void> signOut() async {
    user = null;
    events.add(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Profile implements BusinessUserProfile {
  @override
  String get id => 'owner';
  @override
  Map<String, dynamic> data() => {
    'name': 'Nombre existente',
    'businessId': 'b',
  };
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Users implements BusinessUserRepository {
  bool named = true;
  bool registered = true;
  Completer<BusinessUserProfile?>? pending;
  @override
  Future<BusinessUserProfile?> find(User u) async => pending != null
      ? pending!.future
      : !registered
      ? null
      : named
      ? Profile()
      : BusinessUserProfile('phone', {'businessId': 'b'});
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Notifications implements NotificationService {
  bool wasReviewed = true, failInvalidation = false;
  int syncCount = 0;
  bool failSync = false;
  @override
  Future<bool> reviewed(String uid) async => wasReviewed;
  @override
  Future<bool> settingsRequired() async => true;
  @override
  Future<AuthorizationStatus> status() async => AuthorizationStatus.denied;
  @override
  Future<void> sync(String uid, {String? token}) async {
    syncCount++;
    if (failSync) throw StateError('FCM no disponible');
  }

  @override
  Stream<String> get refresh => const Stream.empty();
  @override
  Future<void> remove(String uid) async {}
  @override
  Future<void> invalidateToken() async {
    if (failInvalidation) throw StateError('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Businesses implements BusinessRepository {
  List<ActiveBusiness> matches = [];
  @override
  Future<ActiveBusiness?> find(String businessId) async => matches.firstOrNull;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late TestAuth auth;
  late Users profiles;
  late Notifications notifications;
  late Businesses businesses;
  late SessionController session;
  setUp(() {
    auth = TestAuth(TestUser());
    profiles = Users();
    notifications = Notifications();
    businesses = Businesses();
    businesses.matches = [const ActiveBusiness(id: 'b', name: 'Negocio')];
    session = SessionController(auth, profiles, notifications, businesses);
  });
  tearDown(() async {
    session.dispose();
    await auth.events.close();
  });
  test('sin sesión dirige a login', () async {
    auth.user = null;
    await session.reload();
    expect(session.step, SessionStep.login);
  });
  test('perfil incompleto pide nombre antes de permisos', () async {
    profiles.named = false;
    await session.reload();
    expect(session.step, SessionStep.name);
    expect(notifications.syncCount, 0);
  });
  test(
    'nombre existente omite captura y solicita notificaciones pendientes',
    () async {
      notifications.wasReviewed = false;
      await session.reload();
      expect(session.step, SessionStep.notifications);
      expect(session.denied, true);
    },
  );
  test('sin vínculo bloquea acceso', () async {
    businesses.matches = [];
    await session.reload();
    expect(session.step, SessionStep.unlinked);
    expect(session.activeBusiness, isNull);
    expect(notifications.syncCount, 0);
  });
  test('un dueño entra y conserva negocio activo', () async {
    businesses.matches = [const ActiveBusiness(id: 'b', name: 'Negocio')];
    await session.reload();
    expect(session.step, SessionStep.home);
    expect(session.activeBusiness?.id, 'b');
  });
  test('un fallo al registrar FCM no interrumpe el acceso y se reintenta al volver', () async {
    notifications.failSync = true;
    await session.reload();
    await Future<void>.delayed(Duration.zero);
    expect(session.step, SessionStep.home);
    expect(session.activeBusiness?.id, 'b');
    expect(session.notificationError, isNotNull);
    expect(notifications.syncCount, 1);

    notifications.failSync = false;
    await session.resumed();
    expect(notifications.syncCount, 2);
    expect(session.notificationError, isNull);
    expect(auth.currentUser, isNotNull);
  });
  test('sin usuario registrado bloquea sin leer clientes', () async {
    profiles.registered = false;
    await session.reload();
    expect(session.step, SessionStep.unlinked);
    expect(notifications.syncCount, 0);
  });
  test('respuesta antigua no restaura sesión cerrada', () async {
    profiles.pending = Completer();
    final loading = session.reload();
    await session.signOut();
    profiles.pending!.complete(Profile());
    await loading;
    await Future<void>.delayed(Duration.zero);
    expect(session.step, SessionStep.login);
    expect(session.activeBusiness, isNull);
  });
  test('fallo remoto de token no impide cerrar sesión', () async {
    notifications.failInvalidation = true;
    await session.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(auth.currentUser, isNull);
    expect(session.step, SessionStep.login);
  });
}
