import 'package:flutter/material.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';
import 'order_status_chip.dart';
import 'order_format.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onOpen,
    this.onAccept,
    this.onReject,
  });
  final BusinessOrder order;
  final VoidCallback onOpen;
  final VoidCallback? onAccept, onReject;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pedido ${order.number}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(orderTime(order.createdAt)),
                Text(
                  order.customerName.isEmpty
                      ? 'Cliente sin nombre disponible'
                      : order.customerName,
                ),
                const SizedBox(height: 8),
                Text(
                  order.lines
                      .map((l) => '${l.quantity} × ${l.name}')
                      .join(', '),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${money(order.totalCents)} · ${OrderPayment.methodLabel(order.paymentMethod)}',
                ),
                OrderStatusChip(
                  status: order.status,
                  waitingPayment:
                      order.status == OrderStatus.pending &&
                      !OrderPayment.actionable(
                        order.paymentMethod,
                        order.paymentStatus,
                      ),
                ),
                if (order.canRespond)
                  Text(
                    order.expired
                        ? 'Tiempo de respuesta superado'
                        : 'Responde en ${businessResponseWindow.inMinutes} minutos desde que el pedido queda disponible',
                  ),
              ],
            ),
          ),
          if (order.canRespond)
            Wrap(
              spacing: 8,
              children: [
                FilledButton(onPressed: onAccept, child: const Text('Aceptar')),
                OutlinedButton(
                  onPressed: onReject,
                  child: const Text('Rechazar'),
                ),
              ],
            ),
          TextButton(onPressed: onOpen, child: const Text('Ver pedido')),
        ],
      ),
    ),
  );
}
