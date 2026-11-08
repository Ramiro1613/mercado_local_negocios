import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:negocios_ml/orders/models/business_order.dart';
import 'package:negocios_ml/orders/models/order_status.dart';
import 'package:negocios_ml/orders/services/orders_controller.dart';
import 'package:negocios_ml/orders/services/orders_repository.dart';
import 'package:negocios_ml/home/pages/start_page.dart';

import 'order_status_test.dart' show fixture;

class TestOrders implements OrdersRepository {
  final list = StreamController<OrderFeed>.broadcast(),
      pending = StreamController<OrderFeed>.broadcast();
  @override
  Stream<OrderFeed> watch(String businessId, {bool incoming = false}) =>
      incoming ? pending.stream : list.stream;
  @override
  Future<void> transition(
    BusinessOrder expected,
    OrderStatus target, {
    String reason = '',
  }) async {}
  @override
  Stream<BusinessOrder?> watchOne(String id, String businessId) =>
      Stream.value(BusinessOrder.fromMap(id, fixture()));
  @override
  Stream<List<OrderHistoryEntry>> history(String id) => Stream.value([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  Future<void> close() async {
    await list.close();
    await pending.close();
  }
}

void main() {
  late TestOrders repo;
  late OrdersController controller;
  setUp(() async {
    await initializeDateFormatting('es_MX');
    repo = TestOrders();
    controller = OrdersController(repo, 'b');
  });
  tearDown(() async {
    controller.dispose();
    await repo.close();
  });
  test(
    'cola conserva varias solicitudes y no repite una ya resuelta',
    () async {
      final a = BusinessOrder.fromMap('a', fixture()),
          b = BusinessOrder.fromMap('b', fixture());
      repo.pending.add(OrderFeed([a, b], false));
      await Future<void>.delayed(Duration.zero);
      expect(controller.incoming.length, 2);
      await controller.transition(a, OrderStatus.confirmed);
      expect(controller.incoming.map((o) => o.id), ['b']);
      repo.pending.add(OrderFeed([a, b], false));
      await Future<void>.delayed(Duration.zero);
      expect(controller.incoming.map((o) => o.id), ['b']);
    },
  );
  test('abrir un pedido prioriza esa solicitud sin perder las otras', () async {
    repo.pending.add(
      OrderFeed([
        BusinessOrder.fromMap('a', fixture()),
        BusinessOrder.fromMap('b', fixture()),
      ], false),
    );
    await Future<void>.delayed(Duration.zero);
    controller.select('b');
    await Future<void>.delayed(Duration.zero);
    expect(controller.incoming.map((o) => o.id), ['b', 'a']);
    expect(controller.tab, 1);
  });
  test('información en caché no dispara solicitud sonora', () async {
    repo.pending.add(OrderFeed([BusinessOrder.fromMap('a', fixture())], true));
    await Future<void>.delayed(Duration.zero);
    expect(controller.incoming, isEmpty);
  });
  testWidgets('listado cabe en pantalla pequeña y muestra pago pendiente', (
    tester,
  ) async {
    tester.view.resetPhysicalSize();
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: StartPage()),
      ),
    );
    repo.list.add(
      OrderFeed([
        BusinessOrder.fromMap(
          'a',
          fixture(
            method: OrderPayment.transfer,
            payment: OrderPayment.pendingSpei,
          ),
        ),
      ], false),
    );
    await tester.pump();
    expect(find.text('Esperando pago'), findsOneWidget);
    expect(find.text('Aceptar'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
