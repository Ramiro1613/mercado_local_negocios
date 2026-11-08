import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../orders/services/orders_controller.dart';
import '../../orders/services/order_native_service.dart';
import '../../orders/widgets/order_actions.dart';
import '../../orders/widgets/order_detail_header.dart';
import '../../orders/widgets/order_product_list.dart';
import '../../orders/widgets/order_totals.dart';
import '../../orders/widgets/order_timeline.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<OrdersController>();
    final order = c.selected;
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del pedido')),
      body: c.selectedId == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Selecciona un pedido de Inicio para ver sus detalles.',
                ),
              ),
            )
          : c.detailLoading
          ? const Center(child: CircularProgressIndicator())
          : c.detailError != null
          ? Center(
              child: TextButton(
                onPressed: c.retryDetail,
                child: Text(c.detailError!),
              ),
            )
          : order == null
          ? const Center(child: Text('El pedido ya no está disponible.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                OrderDetailHeader(order: order),
                const SizedBox(height: 20),
                Text('Cliente', style: Theme.of(context).textTheme.titleLarge),
                Text(
                  order.customerName.isEmpty
                      ? 'Nombre no disponible'
                      : order.customerName,
                ),
                if (order.customerPhone.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        await OrderNativeService().call(order.customerPhone);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No se pudo abrir la llamada.'),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.call_outlined),
                    label: Text(order.customerPhone),
                  )
                else
                  const Text('Teléfono no disponible'),
                const SizedBox(height: 16),
                Text(
                  'Dirección de entrega',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  order.address.isEmpty
                      ? 'Dirección no disponible'
                      : order.address,
                ),
                if (order.references.isNotEmpty)
                  Text('Referencias: ${order.references}'),
                const SizedBox(height: 20),
                OrderProductList(lines: order.lines),
                OrderTotals(order: order),
                if (order.instructions.isNotEmpty) ...[
                  Text(
                    'Notas del cliente',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(order.instructions),
                ],
                const SizedBox(height: 16),
                Text(
                  'Repartidor',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  order.driverName.isEmpty
                      ? 'Aún no hay repartidor asignado'
                      : order.driverName,
                ),
                if (order.driverPhone.isNotEmpty) Text(order.driverPhone),
                const SizedBox(height: 20),
                OrderTimeline(
                  entries: c.timeline,
                  error: c.historyError,
                  onRetry: c.retryDetail,
                ),
                const SizedBox(height: 20),
                if (c.actionError != null)
                  Text(
                    c.actionError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (c.busy) const LinearProgressIndicator(),
                OrderActions(order: order, controller: c),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
