import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de la lista de encargos.
class OrdersViewModel extends BaseViewModel with NavigatorMixin {
  OrdersViewModel(this._orderRepository, BatchRepository batchRepository) {
    _subs = [
      _orderRepository.watchChanges.listen((_) => load()),
      batchRepository.watchChanges.listen((_) => load()),
    ];
  }

  final OrderRepository _orderRepository;
  late final List<StreamSubscription<void>> _subs;

  Map<OrderDueGroup, List<CustomerOrder>> _pending = const {};
  List<CustomerOrder> _finished = const [];
  OrderNeeds? _needs;
  bool _hasError = false;

  bool get hasData => _needs != null;
  @override
  bool get hasError => _hasError;
  bool get isEmpty => _pending.isEmpty && _finished.isEmpty;
  List<CustomerOrder> get finished => _finished;

  List<CustomerOrder> pendingIn(OrderDueGroup group) =>
      _pending[group] ?? const [];

  List<OrderLineCoverage> coverageOf(CustomerOrder order) =>
      _needs?.forOrder(order.id) ?? const [];

  Future<void> load() async {
    _hasError = false;
    try {
      await runBusyFuture(_load());
    } catch (_) {
      _hasError = true;
    }
    notifyListeners();
  }

  Future<void> _load() async {
    final pending = await _orderRepository.getPendingOrders();
    final finished = await _orderRepository.getFinishedOrders();
    final needs = await _orderRepository.getNeeds();
    final now = DateTime.now();
    final groups = <OrderDueGroup, List<CustomerOrder>>{};
    for (final order in pending) {
      groups.putIfAbsent(order.dueGroup(now), () => []).add(order);
    }
    _pending = groups;
    _finished = finished;
    _needs = needs;
  }

  void goBack() => navigationService.back();

  void openNew() => navigationService.navigateToOrderEditorView();

  void openOrder(CustomerOrder order) =>
      navigationService.navigateToOrderDetailView(orderId: order.id);

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    super.dispose();
  }
}
