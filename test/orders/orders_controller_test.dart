import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:negocios_ml/orders/models/business_order.dart';
import 'package:negocios_ml/orders/models/order_status.dart';
import 'package:negocios_ml/orders/services/orders_controller.dart';
import 'package:negocios_ml/orders/services/orders_repository.dart';
import 'package:negocios_ml/orders/widgets/order_actions.dart';
import 'package:negocios_ml/home/pages/start_page.dart';

import 'order_status_test.dart' show fixture;

class TestOrders implements OrdersRepository {
  OrderStatus? lastTarget;
  int? lastPreparationMinutes;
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
    int? preparationMinutes,
  }) async {
    lastTarget = target;
    lastPreparationMinutes = preparationMinutes;
  }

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
  test(
    'una cancelación retira la oferta y pasa el pedido a finalizados',
    () async {
      final order = BusinessOrder.fromMap(
        'a',
        fixture(status: OrderStatus.preparing),
      );
      expect(
        await controller.transition(
          order,
          OrderStatus.cancelledByBusiness,
          reason: 'Negocio cerrado',
        ),
        isTrue,
      );
      expect(repo.lastTarget, OrderStatus.cancelledByBusiness);

      final cancelled = BusinessOrder.fromMap(
        'a',
        fixture(status: OrderStatus.cancelledByBusiness),
      );
      repo.pending.add(const OrderFeed([], false));
      repo.list.add(OrderFeed([cancelled], false));
      await Future<void>.delayed(Duration.zero);
      expect(controller.incoming, isEmpty);
      controller.setGroup(2);
      expect(controller.visible.single.status, OrderStatus.cancelledByBusiness);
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

  testWidgets('acepta con una estimación para iniciar el despacho', (
    tester,
  ) async {
    repo.list.add(const OrderFeed([], false));
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderActions(
            order: BusinessOrder.fromMap('a', fixture()),
            controller: controller,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();
    expect(repo.lastTarget, isNull);
    await tester.enterText(find.byType(TextFormField), '15');
    await tester.tap(find.text('Aceptar y buscar repartidor'));
    await tester.pumpAndSettle();
    expect(repo.lastTarget, OrderStatus.confirmed);
    expect(repo.lastPreparationMinutes, 15);
  });

  testWidgets('pide minutos al iniciar preparación y permite marcar listo', (
    tester,
  ) async {
    Widget actions(OrderStatus status) => MaterialApp(
      home: Scaffold(
        body: OrderActions(
          order: BusinessOrder.fromMap('a', fixture(status: status)),
          controller: controller,
        ),
      ),
    );
    await tester.pumpWidget(actions(OrderStatus.confirmed));
    repo.list.add(const OrderFeed([], false));
    await tester.pump();
    await tester.pumpWidget(actions(OrderStatus.confirmed));
    await tester.tap(find.text('Comenzar a preparar'));
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'Iniciar preparación');
    await tester.enterText(find.byType(TextFormField), '181');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Ingresa entre 1 y 180 minutos.'), findsOneWidget);
    expect(repo.lastTarget, isNull);

    await tester.enterText(find.byType(TextFormField), '25');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repo.lastTarget, OrderStatus.preparing);
    expect(repo.lastPreparationMinutes, 25);

    await tester.pumpWidget(actions(OrderStatus.preparing));
    await tester.tap(find.text('Marcar como listo'));
    await tester.pumpAndSettle();
    expect(repo.lastTarget, OrderStatus.readyForPickup);
    expect(repo.lastPreparationMinutes, isNull);
  });
}
