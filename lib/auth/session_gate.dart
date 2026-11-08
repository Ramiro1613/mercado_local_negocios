import '../orders/services/orders_controller.dart';
import '../orders/services/orders_repository.dart';
import '../home/home_shell.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../onboarding/name_page.dart';
import '../onboarding/notifications_page.dart';
import 'login_page.dart';
import 'phone_auth_controller.dart';
import 'session_controller.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<SessionController>().resumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SessionController>();
    return switch (s.step) {
      SessionStep.loading => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      SessionStep.login => LoginPage(
        controller: context.read<PhoneAuthController>(),
      ),
      SessionStep.name => NamePage(onSave: s.saveName, onSignOut: s.signOut),
      SessionStep.notifications => NotificationsPage(
        busy: s.busy,
        denied: s.denied,
        error: s.notificationError,
        onRequest: s.requestNotifications,
        onContinue: s.continueNotifications,
        onSettings: s.openSettings,
        onSignOut: s.signOut,
      ),
      SessionStep.home => ChangeNotifierProvider(
        key: ValueKey(s.activeBusiness!.id),
        create: (_) =>
            OrdersController(OrdersRepository(), s.activeBusiness!.id),
        child: const HomeShell(),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Acceso al negocio')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.step == SessionStep.unlinked
                      ? 'Tu cuenta aún no está vinculada a un negocio. Contacta al administrador'
                      : s.error ?? 'No se pudo verificar tu acceso.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: s.busy ? null : s.reload,
                  child: const Text('Reintentar'),
                ),
                TextButton(
                  onPressed: s.busy ? null : s.signOut,
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    };
  }
}
