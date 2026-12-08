import 'package:flutter/material.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';
import '../services/orders_controller.dart';

Future<bool> performOrderAction(
  BuildContext context,
  OrdersController controller,
  BusinessOrder order,
  OrderStatus target,
) async {
  String reason = '';
  int? preparationMinutes;
  if (needsReason(target)) {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => ReasonDialog(
        title: target == OrderStatus.rejected
            ? 'Rechazar pedido'
            : 'Cancelar pedido',
      ),
    );
    if (result == null) return false;
    reason = result;
  }
  if (!context.mounted) return false;
  if (target == OrderStatus.confirmed ||
      (target == OrderStatus.preparing && order.preparationMinutes == null)) {
    preparationMinutes = await showDialog<int>(
      context: context,
      builder: (_) =>
          _PreparationDialog(accepting: target == OrderStatus.confirmed),
    );
    if (preparationMinutes == null) return false;
  }
  final changed = await controller.transition(
    order,
    target,
    reason: reason,
    preparationMinutes: preparationMinutes,
  );
  if (changed && target == OrderStatus.confirmed && context.mounted) {
    controller.select(order.id);
  }
  return changed;
}

class _PreparationDialog extends StatefulWidget {
  const _PreparationDialog({required this.accepting});

  final bool accepting;

  @override
  State<_PreparationDialog> createState() => _PreparationDialogState();
}

class _PreparationDialogState extends State<_PreparationDialog> {
  final _form = GlobalKey<FormState>();
  int? _minutes;

  void _submit() {
    if (_form.currentState!.validate()) Navigator.pop(context, _minutes);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.accepting ? 'Aceptar pedido' : 'Iniciar preparación'),
    content: Form(
      key: _form,
      child: TextFormField(
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Tiempo estimado en minutos',
          helperText: 'El cliente y el repartidor verán esta estimación.',
        ),
        onChanged: (value) => _minutes = int.tryParse(value.trim()),
        validator: (_) => _minutes == null || _minutes! < 1 || _minutes! > 180
            ? 'Ingresa entre 1 y 180 minutos.'
            : null,
        onFieldSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Volver'),
      ),
      FilledButton(
        onPressed: _submit,
        child: Text(
          widget.accepting
              ? 'Aceptar y buscar repartidor'
              : 'Iniciar preparación',
        ),
      ),
    ],
  );
}

class ReasonDialog extends StatefulWidget {
  const ReasonDialog({super.key, required this.title});
  final String title;
  @override
  State<ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<ReasonDialog> {
  String _choice = rejectionReasons.first;
  final _text = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _choice,
              isExpanded: true,
              items: rejectionReasons
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (value) => setState(() => _choice = value!),
              decoration: const InputDecoration(labelText: 'Motivo'),
            ),
            TextFormField(
              controller: _text,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Explica el motivo'),
              validator: (v) =>
                  _choice == rejectionReasons.last && (v ?? '').trim().isEmpty
                  ? 'Escribe el motivo.'
                  : null,
            ),
            const Text('El cliente será informado de esta decisión.'),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Volver'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(
              context,
              _text.text.trim().isEmpty
                  ? _choice
                  : '$_choice: ${_text.text.trim()}',
            );
          }
        },
        child: const Text('Confirmar'),
      ),
    ],
  );
}

class OrderActions extends StatelessWidget {
  const OrderActions({
    super.key,
    required this.order,
    required this.controller,
  });
  final BusinessOrder order;
  final OrdersController controller;
  @override
  Widget build(BuildContext context) {
    final choices =
        [
          if (order.status == OrderStatus.pending) OrderStatus.confirmed,
          if (order.status == OrderStatus.pending) OrderStatus.rejected,
          if (order.status == OrderStatus.confirmed) OrderStatus.preparing,
          if (order.status == OrderStatus.preparing) OrderStatus.readyForPickup,
          OrderStatus.cancelledByBusiness,
        ].where(
          (s) => canBusinessTransition(
            order.status,
            s,
            paymentMethod: order.paymentMethod,
            paymentStatus: order.paymentStatus,
          ),
        );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final target in choices)
          FilledButton(
            onPressed: controller.busy || controller.cached
                ? null
                : () => performOrderAction(context, controller, order, target),
            child: Text(switch (target) {
              OrderStatus.confirmed => 'Aceptar',
              OrderStatus.rejected => 'Rechazar',
              OrderStatus.preparing => 'Comenzar a preparar',
              OrderStatus.readyForPickup => 'Marcar como listo',
              _ => 'Cancelar pedido',
            }),
          ),
      ],
    );
  }
}
