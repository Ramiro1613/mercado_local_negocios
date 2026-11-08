import 'dart:async';

import 'package:flutter/material.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';
import '../services/order_native_service.dart';
import '../services/orders_controller.dart';
import 'order_product_list.dart';
import 'order_totals.dart';
import 'order_actions.dart';

class IncomingOrder extends StatefulWidget {
  const IncomingOrder({
    super.key,
    required this.order,
    required this.controller,
    required this.queued,
  });
  final BusinessOrder order;
  final OrdersController controller;
  final int queued;
  @override
  State<IncomingOrder> createState() => _IncomingOrderState();
}

class _IncomingOrderState extends State<IncomingOrder>
    with WidgetsBindingObserver {
  final _native = OrderNativeService();
  Timer? _timer;
  bool _active = true, _soundError = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _active =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _start();
  }

  void _start() {
    _timer?.cancel();
    if (!_active) return;
    _alert();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _alert());
  }

  Future<void> _alert() async {
    try {
      await _native.alert();
    } catch (_) {
      if (mounted && !_soundError) setState(() => _soundError = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) {
      _start();
    } else {
      _timer?.cancel();
      unawaited(_native.stop().catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_native.stop().catchError((_) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.notifications_active_outlined, size: 48),
            Text(
              'Nueva solicitud ${widget.order.number}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('${widget.queued} solicitud(es) en espera'),
            Text(
              widget.order.expired
                  ? 'Tiempo de respuesta superado'
                  : 'El negocio dispone de ${businessResponseWindow.inMinutes} minutos para responder',
            ),
            if (_soundError)
              const Text(
                'No se pudo reproducir la alerta. Revisa el sonido de este dispositivo.',
              ),
            const SizedBox(height: 16),
            Text(
              widget.order.customerName.isEmpty
                  ? 'Cliente'
                  : widget.order.customerName,
            ),
            OrderProductList(lines: widget.order.lines),
            OrderTotals(order: widget.order),
            if (widget.order.instructions.isNotEmpty)
              Text('Notas: ${widget.order.instructions}'),
            if (widget.controller.actionError != null)
              Text(
                widget.controller.actionError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (widget.controller.busy) const LinearProgressIndicator(),
            Wrap(
              spacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: widget.controller.busy
                      ? null
                      : () => performOrderAction(
                          context,
                          widget.controller,
                          widget.order,
                          OrderStatus.confirmed,
                        ),
                  icon: const Icon(Icons.check),
                  label: const Text('Aceptar'),
                ),
                OutlinedButton(
                  onPressed: widget.controller.busy
                      ? null
                      : () => performOrderAction(
                          context,
                          widget.controller,
                          widget.order,
                          OrderStatus.rejected,
                        ),
                  child: const Text('Rechazar'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
