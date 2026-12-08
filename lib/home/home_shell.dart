import 'dart:async';

import '../orders/services/order_native_service.dart';
import '../orders/services/order_push_notifications.dart';
import '../orders/widgets/incoming_order.dart';
import '../orders/services/orders_controller.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/session_controller.dart';
import '../menu/menu_page.dart';
import 'pages/start_page.dart';
import 'pages/order_detail_page.dart';
import 'pages/settings_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final _native = OrderNativeService();
  final _posted = <String>{};
  late final OrdersController _orders;

  @override
  void initState() {
    super.initState();
    _orders = context.read<OrdersController>();
    _orders.addListener(_updateAlerts);
    WidgetsBinding.instance.addObserver(this);
    OrderPushNotifications.instance.pending.addListener(_push);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _push();
        _updateAlerts();
      }
    });
  }

  void _updateAlerts() {
    final pending = _orders.incoming.where((order) => !order.expired);
    final current = pending.map((order) => order.id).toSet();
    for (final id in _posted.difference(current)) {
      _posted.remove(id);
      unawaited(_native.stop(id).catchError((Object _) {}));
    }
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    for (final order in pending) {
      if (_posted.add(order.id)) {
        unawaited(
          _native.alert(order.id, order.number).catchError((Object error) {
            debugPrint('No se pudo publicar el aviso local del pedido.');
          }),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_orders.error != null || _orders.incomingError != null) {
      _orders.reload();
    }
    _updateAlerts();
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
    _orders.removeListener(_updateAlerts);
    WidgetsBinding.instance.removeObserver(this);
    for (final id in _posted) {
      unawaited(_native.stop(id).catchError((Object _) {}));
    }
    OrderPushNotifications.instance.pending.removeListener(_push);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final orders = context.watch<OrdersController>();
    final business = session.activeBusiness!;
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
                  children: [
                    const StartPage(),
                    const OrderDetailPage(),
                    const SettingsPage(),
                    MenuPage(
                      businessId: business.id,
                      businessName: business.name,
                    ),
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
                label: 'Pedidos',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Detalle',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                label: 'Ajustes',
              ),
              NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                label: 'Menú',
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
