import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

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
    home: const Scaffold(body: Center(child: Text('Preparando Negocios'))),
  );
}
