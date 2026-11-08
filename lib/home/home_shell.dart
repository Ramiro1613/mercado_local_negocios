import '../orders/services/order_push_notifications.dart';
import '../orders/widgets/incoming_order.dart';
import '../orders/services/orders_controller.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/session_controller.dart';
import 'pages/start_page.dart';
import 'pages/order_detail_page.dart';
import 'pages/settings_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    OrderPushNotifications.instance.pending.addListener(_push);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _push();
    });
  }

  void _push() {
    final link = OrderPushNotifications.instance.pending.value;
    if (link == null) return;
    final c = context.read<OrdersController>();
    if (link['businessId'] == c.businessId) {
      c.select(link['orderId']!);
    }
    OrderPushNotifications.instance.clear();
  }

  @override
  void dispose() {
    OrderPushNotifications.instance.pending.removeListener(_push);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final orders = context.watch<OrdersController>();
    return Stack(
      children: [
        Scaffold(
          body: Column(
            children: [
              if (session.notificationError != null)
                SafeArea(
                  bottom: false,
                  child: MaterialBanner(
                    content: Text(session.notificationError!),
                    actions: [
                      TextButton(
                        onPressed: session.retryToken,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: orders.tab,
                  children: const [
                    StartPage(),
                    OrderDetailPage(),
                    SettingsPage(),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: orders.tab,
            onDestinationSelected: orders.setTab,
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: orders.newCount > 0,
                  label: Text(orders.newCount.toString()),
                  child: const Icon(Icons.home_outlined),
                ),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Detalle del pedido',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                label: 'Configuración',
              ),
            ],
          ),
        ),
        if (orders.incoming.isNotEmpty)
          IncomingOrder(
            key: ValueKey(orders.incoming.first.id),
            order: orders.incoming.first,
            controller: orders,
            queued: orders.incoming.length,
          ),
      ],
    );
  }
}
