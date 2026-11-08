import 'package:flutter/material.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    super.key,
    required this.busy,
    required this.denied,
    required this.onRequest,
    required this.onContinue,
    required this.onSettings,
    required this.onSignOut,
    this.error,
  });
  final bool busy, denied;
  final String? error;
  final VoidCallback onRequest, onContinue, onSettings, onSignOut;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notificaciones')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.notifications_outlined, size: 64),
          const SizedBox(height: 16),
          const Text(
            'Activa las notificaciones para recibir avisos de nuevos pedidos y cambios en tu negocio.',
          ),
          if (denied)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Las notificaciones están desactivadas. Puedes habilitarlas en los ajustes del sistema.',
              ),
            ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: busy
                ? null
                : denied
                ? onSettings
                : onRequest,
            child: Text(denied ? 'Abrir ajustes' : 'Permitir notificaciones'),
          ),
          TextButton(
            onPressed: busy ? null : onContinue,
            child: const Text('Continuar'),
          ),
          TextButton(
            onPressed: busy ? null : onSignOut,
            child: const Text('Cerrar sesión'),
          ),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    ),
  );
}
