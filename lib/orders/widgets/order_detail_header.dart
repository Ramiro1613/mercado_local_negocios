import 'package:flutter/material.dart';

import '../models/business_order.dart';
import 'order_status_chip.dart';
import 'order_format.dart';

class OrderDetailHeader extends StatelessWidget {
  const OrderDetailHeader({super.key, required this.order});
  final BusinessOrder order;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Pedido ${order.number}',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      Text(orderTime(order.createdAt)),
      OrderStatusChip(status: order.status),
      if (order.preparationMinutes case final minutes?)
        Text('Tiempo de preparación indicado: $minutes min'),
      if (order.statusReason.isNotEmpty) Text('Motivo: ${order.statusReason}'),
    ],
  );
}
