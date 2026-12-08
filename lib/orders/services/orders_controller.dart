import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/business_order.dart';
import '../models/order_status.dart';
import 'orders_repository.dart';

class OrdersController extends ChangeNotifier {
  OrdersController(this.repository, this.businessId) {
    reload();
    _clock = Timer.periodic(const Duration(seconds: 15), (_) => _emit());
  }
  final OrdersRepository repository;
  final String businessId;
  StreamSubscription<OrderFeed>? _list, _pending;
  StreamSubscription<BusinessOrder?>? _detail;
  StreamSubscription<List<OrderHistoryEntry>>? _history;
  late final Timer _clock;
  bool _disposed = false;
  int _feedGeneration = 0;
  bool loading = true, cached = true, busy = false, detailLoading = false;
  String? error, detailError, historyError, incomingError, actionError;
  String? selectedId;
  List<BusinessOrder> orders = [], _incoming = [];
  final Set<String> _handled = {};
  List<BusinessOrder> get incoming {
    final queue = _incoming.where((o) => !_handled.contains(o.id)).toList();
    return [
      ...queue.where((o) => o.id == selectedId),
      ...queue.where((o) => o.id != selectedId),
    ];
  }

  BusinessOrder? selected;
  List<OrderHistoryEntry> timeline = [];
  int tab = 0, group = 0;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  List<BusinessOrder> get visible => orders
      .where(
        (o) => switch (group) {
          0 => o.status == OrderStatus.pending && o.active,
          1 => o.status != OrderStatus.pending && o.active,
          _ => !o.active,
        },
      )
      .toList();
  int get newCount => incoming.length;
  void setTab(int value) {
    tab = value;
    _emit();
  }

  void setGroup(int value) {
    group = value;
    _emit();
  }

  void reload() {
    _list?.cancel();
    _pending?.cancel();
    final generation = ++_feedGeneration;
    loading = true;
    cached = true;
    _incoming = [];
    error = null;
    incomingError = null;
    _emit();
    _list = repository
        .watch(businessId)
        .listen(
          (feed) {
            if (_disposed || generation != _feedGeneration) return;
            orders = feed.orders;
            cached = feed.cached;
            loading = false;
            error = null;
            _emit();
          },
          onError: (Object e) {
            if (_disposed || generation != _feedGeneration) return;
            cached = true;
            loading = false;
            error = 'No se pudieron cargar los pedidos. Revisa conexión, permisos e índices.';
            _emit();
          },
        );
    _pending = repository
        .watch(businessId, incoming: true)
        .listen(
          (feed) {
            if (_disposed || generation != _feedGeneration) return;
            _incoming = feed.cached
                ? []
                : feed.orders.where((o) => o.canRespond).toList();
            incomingError = null;
            _emit();
          },
          onError: (Object e) {
            if (_disposed || generation != _feedGeneration) return;
            _incoming = [];
            incomingError = 'No se pudo escuchar la cola de solicitudes. Reintenta y revisa los índices.';
            _emit();
          },
        );
  }

  void select(String id) {
    if (selectedId == id) {
      tab = 1;
      _emit();
      return;
    }
    _detail?.cancel();
    _history?.cancel();
    selectedId = id;
    selected = null;
    timeline = [];
    detailError = null;
    historyError = null;
    detailLoading = true;
    tab = 1;
    _emit();
    _detail = repository
        .watchOne(id, businessId)
        .listen(
          (order) {
            selected = order;
            detailLoading = false;
            detailError = null;
            _emit();
          },
          onError: (Object e) {
            selected = null;
            detailLoading = false;
            detailError =
                'No se pudo abrir el pedido. Puede haber cambiado tu acceso.';
            _emit();
          },
        );
    _history = repository
        .history(id)
        .listen(
          (entries) {
            timeline = entries;
            historyError = null;
            _emit();
          },
          onError: (Object e) {
            historyError = 'No se pudo cargar el historial.';
            _emit();
          },
        );
  }

  void retryDetail() {
    final id = selectedId;
    selectedId = null;
    if (id != null) select(id);
  }

  Future<bool> transition(
    BusinessOrder order,
    OrderStatus target, {
    String reason = '',
    int? preparationMinutes,
  }) async {
    if (busy) return false;
    busy = true;
    actionError = null;
    _emit();
    try {
      await repository.transition(
        order,
        target,
        reason: reason,
        preparationMinutes: preparationMinutes,
      );
      _handled.add(order.id);
      return true;
    } catch (e) {
      actionError = e is OrderConflict ? e.message : 'No se pudo actualizar el pedido. Revisa conexión y permisos y reintenta.';
      return false;
    } finally {
      busy = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clock.cancel();
    _list?.cancel();
    _pending?.cancel();
    _detail?.cancel();
    _history?.cancel();
    super.dispose();
  }
}
