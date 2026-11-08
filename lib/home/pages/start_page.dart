import 'package:flutter/material.dart';

class StartPage extends StatelessWidget {
  const StartPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Inicio')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Aquí verás la actividad de tu negocio.'),
      ),
    ),
  );
}
