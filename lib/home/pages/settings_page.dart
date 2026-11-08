import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configuración')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Aquí podrás configurar tu negocio.'),
      ),
    ),
  );
}
