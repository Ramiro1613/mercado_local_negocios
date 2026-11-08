import 'package:flutter/material.dart';

import '../models/order_status.dart';

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({
    super.key,
    required this.status,
    this.waitingPayment = false,
  });
  final OrderStatus status;
  final bool waitingPayment;
  @override
  Widget build(BuildContext context) {
    final color = status.color(Theme.of(context).colorScheme);
    return Chip(
      label: Text(waitingPayment ? 'Esperando pago' : status.label),
      side: BorderSide(color: color),
      labelStyle: TextStyle(color: color),
    );
  }
}
