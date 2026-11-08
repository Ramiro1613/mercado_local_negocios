import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_ml/auth/phone_auth_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() {
  test('traduce errores de SMS', () {
    expect(
      PhoneAuthController.message(
        FirebaseAuthException(code: 'invalid-verification-code'),
        'Error',
      ),
      contains('código no es correcto'),
    );
    expect(
      PhoneAuthController.message(
        FirebaseAuthException(code: 'session-expired'),
        'Error',
      ),
      contains('venció'),
    );
  });
}
