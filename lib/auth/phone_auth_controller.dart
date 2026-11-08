import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PhoneAuthController extends ChangeNotifier {
  PhoneAuthController(this.auth) {
    _session = auth.authStateChanges().listen((user) {
      if (user == null && !_disposed) {
        _attempt++;
        verificationId = null;
        confirmation = null;
        resendToken = null;
        sending = false;
        verifying = false;
        error = null;
        _emit();
      }
    });
  }
  late final StreamSubscription<User?> _session;
  final FirebaseAuth auth;
  String? verificationId;
  ConfirmationResult? confirmation;
  int? resendToken;
  String number = '';
  String? error;
  bool sending = false;
  bool verifying = false;
  int _attempt = 0;
  bool _disposed = false;
  bool get hasCode => verificationId != null || confirmation != null;
  bool get busy => sending || verifying;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  static String message(Object e, String fallback) =>
      switch (e is FirebaseAuthException ? e.code : null) {
        'invalid-phone-number' => 'El número de teléfono no es válido.',
        'too-many-requests' =>
          'Se realizaron demasiados intentos. Inténtalo más tarde.',
        'operation-not-allowed' =>
          'La autenticación por teléfono no está habilitada en Firebase.',
        'invalid-verification-code' =>
          'El código no es correcto. Revísalo e inténtalo de nuevo.',
        'session-expired' =>
          'El código venció. Solicita uno nuevo para continuar.',
        'network-request-failed' => 'Revisa tu conexión e inténtalo de nuevo.',
        _ => fallback,
      };
  Future<void> send(String phone, {bool resend = false}) async {
    if (busy) return;
    number = phone.replaceAll(RegExp(r'[\s()-]'), '');
    sending = true;
    error = null;
    _emit();
    final attempt = ++_attempt;
    bool active() => !_disposed && attempt == _attempt;
    void failed(Object e) {
      if (!active()) return;
      sending = false;
      error = message(e, 'No se pudo enviar el código. Inténtalo de nuevo.');
      _emit();
    }

    try {
      if (kIsWeb) {
        final result = await auth.signInWithPhoneNumber(number);
        if (active()) {
          confirmation = result;
          sending = false;
          _emit();
        }
      } else {
        await auth.verifyPhoneNumber(
          phoneNumber: number,
          timeout: const Duration(seconds: 60),
          forceResendingToken: resend ? resendToken : null,
          verificationCompleted: (credential) async {
            if (active()) await verify('', automatic: credential);
          },
          verificationFailed: failed,
          codeSent: (id, token) {
            if (active()) {
              verificationId = id;
              resendToken = token;
              sending = false;
              _emit();
            }
          },
          codeAutoRetrievalTimeout: (id) {
            if (active() && sending) {
              verificationId = id;
              sending = false;
              _emit();
            }
          },
        );
      }
    } catch (e) {
      failed(e);
    }
  }

  Future<void> verify(String code, {PhoneAuthCredential? automatic}) async {
    if (verifying || (automatic == null && (sending || !hasCode))) return;
    verifying = true;
    error = null;
    _emit();
    try {
      if (confirmation != null && automatic == null) {
        await confirmation!.confirm(code.trim());
      } else {
        await auth.signInWithCredential(
          automatic ??
              PhoneAuthProvider.credential(
                verificationId: verificationId!,
                smsCode: code.trim(),
              ),
        );
      }
    } catch (e) {
      error = message(e, 'No se pudo validar el código. Inténtalo de nuevo.');
    } finally {
      verifying = false;
      if (automatic != null) sending = false;
      _emit();
    }
  }

  void changeNumber() {
    if (busy) return;
    _attempt++;
    verificationId = null;
    confirmation = null;
    resendToken = null;
    error = null;
    _emit();
  }

  @override
  void dispose() {
    _session.cancel();
    _disposed = true;
    _attempt++;
    super.dispose();
  }
}
