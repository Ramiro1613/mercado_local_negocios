import 'package:flutter/material.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';
import 'order_format.dart';

class OrderTotals extends StatelessWidget {
  const OrderTotals({super.key, required this.order});
  final BusinessOrder order;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Subtotal: ${money(order.subtotalCents)}'),
          Text('Envío: ${money(order.deliveryCents)}'),
          const Divider(),
          Text(
            'Total: ${money(order.totalCents)}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(OrderPayment.methodLabel(order.paymentMethod)),
          Text(OrderPayment.label(order.paymentStatus)),
        ],
      ),
    ),
  );
}
