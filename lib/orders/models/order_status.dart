import 'package:flutter/material.dart';

enum OrderStatus {
  pending('pending', 'Esperando aceptación'),
  confirmed('confirmed', 'Aceptado'),
  preparing('preparing', 'En preparación'),
  readyForPickup('ready_for_pickup', 'Listo para recoger'),
  driverAssigned('driver_assigned', 'Repartidor asignado'),
  pickedUp('picked_up', 'Recogido'),
  onTheWay('on_the_way', 'En camino'),
  delivered('delivered', 'Entregado'),
  rejected('rejected', 'Rechazado'),
  cancelledByBusiness('cancelled_by_business', 'Cancelado por el negocio'),
  cancelledByCustomer('cancelled_by_customer', 'Cancelado por el cliente'),
  cancelled('cancelled', 'Cancelado por el sistema'),
  deliveryFailed('delivery_failed', 'Entrega fallida'),
  unknown('unknown', 'Estado desconocido');

  const OrderStatus(this.value, this.label);
  final String value, label;
  static OrderStatus parse(Object? value) =>
      values.firstWhere((s) => s.value == value, orElse: () => unknown);
  bool get terminal => {
    delivered,
    rejected,
    cancelledByBusiness,
    cancelledByCustomer,
    cancelled,
    deliveryFailed,
  }.contains(this);
  Color color(ColorScheme scheme) => switch (this) {
    delivered => scheme.primary,
    rejected ||
    cancelledByBusiness ||
    cancelledByCustomer ||
    cancelled ||
    deliveryFailed => scheme.error,
    pending => scheme.tertiary,
    _ => scheme.secondary,
  };
}

class OrderPayment {
  static const pending = 'pending',
      pendingSpei = 'pending_spei',
      paid = 'paid',
      cancelled = 'cancelled';
  static const transfer = 'transfer', cash = 'cash', card = 'card';
  static bool actionable(String method, String status) =>
      status != cancelled &&
      status != pendingSpei &&
      (method == cash || status == paid);
  static String label(String status) => switch (status) {
    pendingSpei => 'Esperando pago SPEI',
    paid => 'Pagado',
    cancelled => 'Pago cancelado',
    pending => 'Pago pendiente',
    _ => 'Estado de pago no disponible',
  };
  static String methodLabel(String method) => switch (method) {
    transfer => 'Transferencia SPEI',
    cash => 'Efectivo',
    card => 'Tarjeta',
    _ => 'Forma de pago no disponible',
  };
}

const businessResponseWindow = Duration(minutes: 5);
const rejectionReasons = [
  'Sin disponibilidad',
  'Producto agotado',
  'Negocio cerrado',
  'Otro motivo',
];
bool canBusinessTransition(
  OrderStatus from,
  OrderStatus to, {
  required String paymentMethod,
  required String paymentStatus,
}) {
  if (paymentStatus == OrderPayment.cancelled) return false;
  if (to != OrderStatus.rejected &&
      to != OrderStatus.cancelledByBusiness &&
      !OrderPayment.actionable(paymentMethod, paymentStatus)) {
    return false;
  }
  return switch (from) {
    OrderStatus.pending => {
      OrderStatus.confirmed,
      OrderStatus.rejected,
      OrderStatus.cancelledByBusiness,
    }.contains(to),
    OrderStatus.confirmed => {
      OrderStatus.preparing,
      OrderStatus.cancelledByBusiness,
    }.contains(to),
    OrderStatus.preparing => {
      OrderStatus.readyForPickup,
      OrderStatus.cancelledByBusiness,
    }.contains(to),
    _ => false,
  };
}

bool needsReason(OrderStatus status) => {
  OrderStatus.rejected,
  OrderStatus.cancelledByBusiness,
  OrderStatus.cancelledByCustomer,
  OrderStatus.cancelled,
  OrderStatus.deliveryFailed,
}.contains(status);
String orderNotification(
  OrderStatus status, {
  String business = 'el negocio',
  String reason = '',
}) {
  final text = switch (status) {
    OrderStatus.confirmed => 'Tu pedido fue aceptado por $business',
    OrderStatus.preparing => 'Estamos preparando tu pedido',
    OrderStatus.readyForPickup =>
      'Tu pedido está listo y esperando al repartidor',
    OrderStatus.driverAssigned => 'Un repartidor aceptó tu pedido',
    OrderStatus.pickedUp => 'El repartidor ya tiene tu pedido',
    OrderStatus.onTheWay => 'Tu pedido va en camino',
    OrderStatus.delivered => '¡Tu pedido fue entregado! Que lo disfrutes',
    OrderStatus.rejected => 'El negocio rechazó tu pedido',
    OrderStatus.cancelledByBusiness => 'El negocio canceló tu pedido',
    OrderStatus.cancelledByCustomer => 'Cancelaste tu pedido',
    OrderStatus.cancelled => 'Tu pedido fue cancelado',
    OrderStatus.deliveryFailed =>
      'No se pudo entregar tu pedido. Contacta a soporte',
    _ => 'Tu pedido se actualizó',
  };
  return reason.trim().isEmpty ? text : '$text. Motivo: ${reason.trim()}';
}
