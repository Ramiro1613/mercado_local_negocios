import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_ml/orders/models/order_status.dart';
import 'package:negocios_ml/orders/models/business_order.dart';
import 'package:negocios_ml/orders/widgets/order_format.dart';

Map<String, dynamic> fixture({
  OrderStatus status = OrderStatus.pending,
  String method = OrderPayment.cash,
  String payment = OrderPayment.pending,
}) => {
  'businessId': 'b',
  'customerId': 'customer',
  'customerName': 'Ana',
  'customerPhone': '+525512345678',
  'businessName': 'Negocio',
  'createdAt': DateTime(2026, 11, 8, 12),
  'status': status.value,
  'statusPayment': payment,
  'paymentMethod': method,
  'lines': [
    {
      'name': 'Platillo',
      'quantity': 2,
      'unitCents': 12500,
      'extraLabels': ['Extra incluido: queso'],
      'instructions': 'Sin cebolla',
    },
  ],
  'subtotalCents': 25000,
  'deliveryCents': 5000,
  'totalCents': 30000,
  'address': 'Calle 1',
  'instructions': 'Tocar timbre',
};
void main() {
  test('respeta centavos y no cobra los extras dos veces', () {
    final order = BusinessOrder.fromMap('order', fixture());
    expect(order.lines.single.totalCents, 25000);
    expect(order.totalCents, 30000);
    expect(money(12550), contains('125.50'));
  });
  test('cash pending permite aceptar; SPEI debe pagarse', () {
    expect(
      canBusinessTransition(
        OrderStatus.pending,
        OrderStatus.confirmed,
        paymentMethod: OrderPayment.cash,
        paymentStatus: OrderPayment.pending,
      ),
      isTrue,
    );
    for (final status in [
      OrderPayment.pendingSpei,
      OrderPayment.pending,
      OrderPayment.cancelled,
    ]) {
      expect(
        canBusinessTransition(
          OrderStatus.pending,
          OrderStatus.confirmed,
          paymentMethod: OrderPayment.transfer,
          paymentStatus: status,
        ),
        isFalse,
      );
    }
    expect(
      canBusinessTransition(
        OrderStatus.pending,
        OrderStatus.confirmed,
        paymentMethod: OrderPayment.transfer,
        paymentStatus: OrderPayment.paid,
      ),
      isTrue,
    );
  });
  test('negocio no salta pasos ni cancela después de preparar', () {
    expect(
      canBusinessTransition(
        OrderStatus.confirmed,
        OrderStatus.readyForPickup,
        paymentMethod: OrderPayment.cash,
        paymentStatus: OrderPayment.pending,
      ),
      isFalse,
    );
    for (final status in [
      OrderStatus.readyForPickup,
      OrderStatus.delivered,
      OrderStatus.rejected,
    ]) {
      expect(
        canBusinessTransition(
          status,
          OrderStatus.cancelledByBusiness,
          paymentMethod: OrderPayment.cash,
          paymentStatus: OrderPayment.pending,
        ),
        isFalse,
      );
    }
  });
  test('rechazo y cancelación requieren motivo', () {
    expect(needsReason(OrderStatus.rejected), isTrue);
    expect(needsReason(OrderStatus.cancelledByBusiness), isTrue);
    expect(needsReason(OrderStatus.confirmed), isFalse);
  });
  test('mensajes cubren todos los estados y agregan motivo', () {
    for (final status in OrderStatus.values.where(
      (s) => s != OrderStatus.pending && s != OrderStatus.unknown,
    )) {
      expect(orderNotification(status), isNot('Tu pedido se actualizó'));
    }
    expect(
      orderNotification(OrderStatus.confirmed, business: 'Mi local'),
      contains('Mi local'),
    );
    expect(
      orderNotification(OrderStatus.rejected, reason: 'Sin stock'),
      contains('Sin stock'),
    );
  });
  test(
    'estado desconocido no habilita acciones y pago cancelado no es activo',
    () {
      expect(OrderStatus.parse('nuevo_estado'), OrderStatus.unknown);
      expect(
        BusinessOrder.fromMap(
          'o',
          fixture(payment: OrderPayment.cancelled),
        ).active,
        isFalse,
      );
    },
  );
}
