import 'package:flutter/material.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalle del pedido')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Aquí verás el detalle de tus pedidos.'),
      ),
    ),
  );
}
