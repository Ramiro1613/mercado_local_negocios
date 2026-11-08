import 'orders/services/order_native_service.dart';
import 'orders/services/order_push_notifications.dart';

import 'package:intl/date_symbol_data_local.dart';

import 'auth/session_gate.dart';
import 'auth/session_controller.dart';
import 'business/business_repository.dart';
import 'services/business_user_repository.dart';
import 'services/notification_service.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth/phone_auth_controller.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('es_MX');
  try {
    await OrderNativeService().initialize();
    await OrderPushNotifications.instance.initialize();
  } catch (_) {
    /* El listado sigue disponible si el dispositivo no soporta avisos. */
  }
  runApp(const NegociosApp());
}

class NegociosApp extends StatelessWidget {
  const NegociosApp({super.key});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider<PhoneAuthController>(
        create: (_) => PhoneAuthController(FirebaseAuth.instance),
      ),
      ChangeNotifierProvider(
        create: (_) => SessionController(
          FirebaseAuth.instance,
          BusinessUserRepository(),
          NotificationService(),
          BusinessRepository(),
        ),
      ),
    ],
    child: MaterialApp(
      title: 'Negocios',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: const SessionGate(),
    ),
  );
}
