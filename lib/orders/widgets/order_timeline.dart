import 'package:flutter/material.dart';

import '../models/business_order.dart';
import 'order_format.dart';

class OrderTimeline extends StatelessWidget {
  const OrderTimeline({
    super.key,
    required this.entries,
    this.error,
    this.onRetry,
  });
  final List<OrderHistoryEntry> entries;
  final String? error;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Historial del pedido',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (error != null)
        TextButton(onPressed: onRetry, child: Text(error!))
      else if (entries.isEmpty)
        const Text('Aún no hay movimientos registrados.'),
      for (final entry in entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.check_circle_outline),
          title: Text(entry.status.label),
          subtitle: Text(
            [
              orderTime(entry.date),
              switch (entry.role) {
                'business' => 'Negocio',
                'customer' => 'Cliente',
                'driver' => 'Repartidor',
                _ => 'Sistema',
              },
              if (entry.uid.isNotEmpty) 'UID: ${entry.uid}',
              if (entry.reason.isNotEmpty) entry.reason,
            ].join('\n'),
          ),
        ),
    ],
  );
}
