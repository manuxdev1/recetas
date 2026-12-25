import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/onboarding/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/guide/guide.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de la pestaña Tandas (S20) con filtros por producto.
class BatchesViewModel extends BaseViewModel with NavigatorMixin {
  BatchesViewModel(
    this._batchRepository,
    this._commerceRepository,
    this._onboardingRepository,
    this._planRepository,
  ) {
    // También avisa cuando cambian las tandas.
    _planSub = _planRepository.watchChanges.listen((_) => load());
    _commerceSub = _commerceRepository.watchChanges.listen((_) => load());
    _onboardingSub = _onboardingRepository.watch.listen((_) => load());
  }

  final BatchRepository _batchRepository;
  final CommerceRepository _commerceRepository;
  final OnboardingRepository _onboardingRepository;
  final BakePlanRepository _planRepository;

  StreamSubscription<void>? _planSub;
  StreamSubscription<void>? _commerceSub;
  StreamSubscription<OnboardingState>? _onboardingSub;

  List<Batch> _allBatches = const [];
  int _plannedCount = 0;
  BakeAdvice? _advice;
  int _adviceLoads = 0;
  String? _selectedProductId;

  String? get selectedProductId => _selectedProductId;
  int get plannedCount => _plannedCount;

  /// `null` mientras no se sabe; la lista de tandas no depende de esto.
  BakeAdvice? get advice => _advice;
  bool get hasAnyBatches => _allBatches.isNotEmpty;

  /// Pares únicos `(productId, productName)` presentes para los chips de filtro.
  List<(String, String)> get productFilters {
    final map = <String, String>{};
    for (final b in _allBatches) {
      map[b.productId] = b.productName;
    }
    return map.entries.map((e) => (e.key, e.value)).toList();
  }

  List<Batch> get _filtered => _selectedProductId == null
      ? _allBatches
      : _allBatches.where((b) => b.productId == _selectedProductId).toList();

  List<Batch> get bakingBatches =>
      _filtered.where((b) => b.status == BatchStatus.baking).toList();

  List<Batch> get pendingQcBatches =>
      _filtered.where((b) => b.status == BatchStatus.pendingQc).toList();

  List<Batch> get completedBatches =>
      _filtered.where((b) => b.status == BatchStatus.completed).toList();

  Future<void> init() => load();

  Future<void> load() async {
    _allBatches = await runBusyFuture(
      _batchRepository.getAllBatches(),
      busyObject: 'batches_load',
    );
    _plannedCount = (await _planRepository.getItems()).length;
    if (_selectedProductId != null &&
        !_allBatches.any((b) => b.productId == _selectedProductId)) {
      _selectedProductId = null;
    }
    notifyListeners();
    notifyGuideSegmentReady('bake_tab');
    unawaited(loadAdvice());
  }

  Future<void> loadAdvice() async {
    final current = ++_adviceLoads;
    BakeAdvice? advice;
    try {
      advice = await _planRepository.getAdvice();
    } catch (_) {
      // Sin consejo la tarjeta sigue abriendo la pantalla, que sí dice el error.
    }
    if (disposed || current != _adviceLoads) return;
    _advice = advice;
    notifyListeners();
  }

  void selectProductFilter(String? productId) {
    _selectedProductId = productId;
    notifyListeners();
  }

  void openBakeFlow() {
    navigationService.navigateToBakeSelectView();
  }

  void openBakeAdvice() => navigationService.navigateToBakeAdviceView();

  void openBakePlan() => navigationService.navigateToBakePlanView();

  void openOvenTimer(Batch batch) {
    navigationService.navigateToOvenTimerView(batchId: batch.id);
  }

  void openQualityCheck(Batch batch) {
    navigationService.navigateToQualityCheckView(batchId: batch.id);
  }

  void openBatchDetail(Batch batch) {
    navigationService.navigateToBatchDetailView(batchId: batch.id);
  }

  @override
  void dispose() {
    _planSub?.cancel();
    _commerceSub?.cancel();
    _onboardingSub?.cancel();
    super.dispose();
  }
}
