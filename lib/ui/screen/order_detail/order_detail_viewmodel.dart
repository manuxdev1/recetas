import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/device/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/device/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel del detalle de un encargo: entregar, cancelar y deshacer.
class OrderDetailViewModel extends BaseViewModel with NavigatorMixin {
  OrderDetailViewModel(
    this._orderRepository,
    BatchRepository batchRepository,
    this._catalogRepository,
    this._notificationsRepository,
  ) {
    _subs = [
      _orderRepository.watchChanges.listen((_) => load()),
      batchRepository.watchChanges.listen((_) => load()),
    ];
  }

  final OrderRepository _orderRepository;
  final CatalogRepository _catalogRepository;
  final NotificationsRepository _notificationsRepository;
  late final List<StreamSubscription<void>> _subs;

  String? _orderId;
  CustomerOrder? _order;
  List<OrderLineCoverage> _coverage = const [];
  bool _hasLoaded = false;
  bool _hasError = false;
  bool _isWorking = false;

  CustomerOrder? get order => _order;
  List<OrderLineCoverage> get coverage => _coverage;
  bool get hasLoaded => _hasLoaded;
  @override
  bool get hasError => _hasError;
  bool get isWorking => _isWorking;

  /// Lo que falta en casa para entregar, sin contar lo prometido a otros: si
  /// las unidades están, él decide a quién se las da.
  List<OrderShortage> get shortages => [
    for (final line in _coverage)
      if (line.needed > line.atHome)
        OrderShortage(
          productId: line.productId,
          productName: line.productName,
          missing: line.needed - line.atHome,
        ),
  ];

  /// Hay algo que no cubre ni lo de casa ni las tandas en curso.
  bool get needsBaking => _coverage.any((l) => l.toBake > 0);

  /// Lo mismo de un solo producto. Si es falso y falta, está en una tanda en
  /// curso y hornear más sería hacerlo dos veces.
  bool needsBakingOf(String productId) =>
      _coverage.any((l) => l.productId == productId && l.toBake > 0);

  /// Entregarlo ahora deja corto a un encargo anterior.
  bool get usesPromisedUnits => _coverage.any((l) => l.missingAtHome > 0);

  Future<void> init(String orderId) {
    _orderId = orderId;
    return load();
  }

  Future<void> load() async {
    final orderId = _orderId;
    if (orderId == null) return;
    _hasError = false;
    try {
      await runBusyFuture(() async {
        final order = await _orderRepository.getOrder(orderId);
        final needs = await _orderRepository.getNeeds();
        _order = order;
        _coverage = needs.forOrder(orderId);
        _hasLoaded = true;
      }());
    } catch (_) {
      _hasError = true;
    }
    notifyListeners();
  }

  /// Ejecuta una sola acción a la vez; devuelve `false` si no se pudo.
  Future<bool> _run(Future<void> Function(String orderId) action) async {
    final orderId = _orderId;
    if (orderId == null || _isWorking) return false;
    _isWorking = true;
    notifyListeners();
    try {
      await action(orderId);
      return true;
    } catch (_) {
      await load();
      return false;
    } finally {
      _isWorking = false;
      notifyListeners();
    }
  }

  Future<bool> deliver(PaymentMethod method) => _run((id) async {
    await _orderRepository.deliverOrder(id, paymentMethod: method);
    unawaited(_notificationsRepository.playSound(BakerySound.cashRegister));
  });

  Future<bool> cancel({required bool keepAdvance}) =>
      _run((id) => _orderRepository.cancelOrder(id, keepAdvance: keepAdvance));

  Future<bool> reopen() => _run(_orderRepository.reopenOrder);

  void edit() => navigationService.navigateToOrderEditorView(orderId: _orderId);

  void bake(String productId) =>
      navigationService.navigateToBakeSelectView(initialProductId: productId);

  /// «Ya lo hice»: anota la tanda terminada con su mejor receta.
  Future<void> recordBatch(String productId) async {
    final versions = await _catalogRepository.getVersionsForProduct(productId);
    if (versions.isEmpty) return bake(productId);
    final best = versions.where((v) => v.isBest).firstOrNull ?? versions.first;
    final detail = await _catalogRepository.getVersionDetail(best.id);
    if (detail == null) return;
    await navigationService.navigateToRecordBatchView(
      draft: buildBatchDraftFromDetail(detail),
    );
  }

  void openBakePlan() => navigationService.navigateToBakePlanView();

  void goBack() => navigationService.back();

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    super.dispose();
  }
}
