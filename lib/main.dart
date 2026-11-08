import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth/login_page.dart';
import 'auth/phone_auth_controller.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const NegociosApp());
}

class NegociosApp extends StatelessWidget {
  const NegociosApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Negocios',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: Provider(
      create: (_) => PhoneAuthController(FirebaseAuth.instance),
      dispose: (_, c) => c.dispose(),
      child: Builder(
        builder: (context) =>
            LoginPage(controller: context.read<PhoneAuthController>()),
      ),
    ),
  );
}
