import 'package:flutter/material.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';
import '../services/orders_controller.dart';
import 'order_product_list.dart';
import 'order_totals.dart';
import 'order_actions.dart';

class IncomingOrder extends StatelessWidget {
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
  Widget build(BuildContext context) => Positioned.fill(
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.notifications_active_outlined, size: 48),
            Text(
              'Nueva solicitud ${order.number}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('$queued solicitud(es) en espera'),
            Text(
              order.expired
                  ? 'Tiempo de respuesta superado'
                  : 'El negocio dispone de ${businessResponseWindow.inMinutes} minutos para responder',
            ),
            const SizedBox(height: 16),
            Text(order.customerName.isEmpty ? 'Cliente' : order.customerName),
            OrderProductList(lines: order.lines),
            OrderTotals(order: order),
            if (order.instructions.isNotEmpty)
              Text('Notas: ${order.instructions}'),
            if (controller.actionError != null)
              Text(
                controller.actionError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (controller.busy) const LinearProgressIndicator(),
            Wrap(
              spacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: controller.busy
                      ? null
                      : () => performOrderAction(
                          context,
                          controller,
                          order,
                          OrderStatus.confirmed,
                        ),
                  icon: const Icon(Icons.check),
                  label: const Text('Aceptar'),
                ),
                OutlinedButton(
                  onPressed: controller.busy
                      ? null
                      : () => performOrderAction(
                          context,
                          controller,
                          order,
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
