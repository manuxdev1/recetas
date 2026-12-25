import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/onboarding/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/guide/guide.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de la pestaña Ventas (S30) conectado a ventas, entregas y cuadres.
class SalesViewModel extends BaseViewModel with NavigatorMixin {
  SalesViewModel(
    this._commerceRepository,
    this._batchRepository,
    this._onboardingRepository,
    this._orderRepository,
  ) {
    _commerceSub = _commerceRepository.watchChanges.listen((_) => load());
    _batchSub = _batchRepository.watchChanges.listen((_) => load());
    _onboardingSub = _onboardingRepository.watch.listen((_) => load());
  }

  final CommerceRepository _commerceRepository;
  final BatchRepository _batchRepository;
  final OnboardingRepository _onboardingRepository;
  final OrderRepository _orderRepository;

  StreamSubscription<void>? _commerceSub;
  StreamSubscription<void>? _batchSub;
  StreamSubscription<OnboardingState>? _onboardingSub;

  SalesFeedPeriod _period = SalesFeedPeriod.today;
  SalesOverview? _overview;
  int _pendingOrders = 0;

  SalesFeedPeriod get period => _period;
  SalesOverview? get overview => _overview;
  int get pendingOrders => _pendingOrders;

  Future<void> init() => load();

  Future<void> load() async {
    _overview = await runBusyFuture(
      _commerceRepository.getSalesOverview(_period),
      busyObject: 'sales_load',
    );
    _pendingOrders = (await _orderRepository.getPendingOrders()).length;
    notifyListeners();
    notifyGuideSegmentReady('sales_tab');
  }

  Future<void> setPeriod(SalesFeedPeriod next) async {
    if (_period == next) return;
    _period = next;
    notifyListeners();
    await load();
  }

  void openQuickSale() {
    navigationService.navigateToQuickSaleView();
  }

  void openDeliver() {
    navigationService.navigateToDeliverView();
  }

  void openSettlement({String? sellingPointId}) {
    navigationService.navigateToSettlementView(
      initialSellingPointId: sellingPointId,
    );
  }

  void openPlaces() {
    navigationService.navigateToPlacesView();
  }

  void openMixedSale() {
    navigationService.navigateToMixedSaleView();
  }

  void openLoss() {
    navigationService.navigateToLossView();
  }

  void openOrders() {
    navigationService.navigateToOrdersView();
  }

  void openSaleDetail(SalesActivityItem item) {
    if (item.kind == SalesActivityKind.homeSale) openSale(item.id);
    if (item.kind == SalesActivityKind.orderAdvance) {
      navigationService.navigateToOrderDetailView(orderId: item.id);
    }
  }

  @override
  void dispose() {
    _commerceSub?.cancel();
    _batchSub?.cancel();
    _onboardingSub?.cancel();
    super.dispose();
  }
}
