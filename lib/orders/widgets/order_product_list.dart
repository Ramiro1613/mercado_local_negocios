import 'package:flutter/material.dart';

import '../models/business_order.dart';
import 'order_format.dart';

class OrderProductList extends StatelessWidget {
  const OrderProductList({super.key, required this.lines});
  final List<OrderLine> lines;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Productos', style: Theme.of(context).textTheme.titleLarge),
      for (final line in lines)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${line.quantity} × ${line.name}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${money(line.unitCents)} por unidad · ${money(line.totalCents)}',
                ),
                for (final extra in line.extraLabels) Text('• $extra'),
                if (line.instructions.isNotEmpty)
                  Text('Notas: ${line.instructions}'),
              ],
            ),
          ),
        ),
    ],
  );
}
