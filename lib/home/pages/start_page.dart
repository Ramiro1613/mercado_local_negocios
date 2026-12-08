import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../orders/services/orders_controller.dart';
import '../../orders/models/order_status.dart';
import '../../orders/widgets/order_card.dart';
import '../../orders/widgets/order_actions.dart';

class StartPage extends StatefulWidget {
  const StartPage({super.key});

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final c = context.watch<OrdersController>();
    final orders = c.visible
        .where(
          (order) =>
              _search.isEmpty ||
              order.number.toLowerCase().contains(_search) ||
              order.customerName.toLowerCase().contains(_search),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos'),
        actions: [
          IconButton(
            onPressed: c.reload,
            tooltip: 'Reintentar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                labelText: 'Buscar por pedido o cliente',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                for (final entry in const {
                  0: 'Nuevos',
                  1: 'En curso',
                  2: 'Historial',
                }.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: c.group == entry.key,
                    onSelected: (_) => c.setGroup(entry.key),
                  ),
              ],
            ),
          ),
          if (c.cached && !c.loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Mostrando información guardada. Conecta a internet para actualizar.',
              ),
            ),
          if (c.incomingError != null)
            TextButton(onPressed: c.reload, child: Text(c.incomingError!)),
          if (c.actionError != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                c.actionError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: c.loading
                ? const Center(child: CircularProgressIndicator())
                : c.error != null
                ? Center(
                    child: TextButton(
                      onPressed: c.reload,
                      child: Text(c.error!),
                    ),
                  )
                : orders.isEmpty
                ? Center(
                    child: Text(
                      _search.isEmpty
                          ? 'No hay pedidos en esta sección.'
                          : 'No se encontraron pedidos que coincidan.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length + 1,
                    itemBuilder: (context, index) {
                      if (index == orders.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Se muestran los 100 pedidos más recientes.',
                          ),
                        );
                      }
                      final order = orders[index];
                      return OrderCard(
                        order: order,
                        onOpen: () => c.select(order.id),
                        onAccept: c.busy || c.cached
                            ? null
                            : () => performOrderAction(
                                context,
                                c,
                                order,
                                OrderStatus.confirmed,
                              ),
                        onReject: c.busy || c.cached
                            ? null
                            : () => performOrderAction(
                                context,
                                c,
                                order,
                                OrderStatus.rejected,
                              ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
