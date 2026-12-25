import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de «Voy a hornear»: qué va a hacer, qué le falta para los encargos
/// y qué tiene que comprar.
class BakePlanViewModel extends BaseViewModel with NavigatorMixin {
  BakePlanViewModel(this._planRepository, this._catalogRepository) {
    _planSub = _planRepository.watchChanges.listen((_) => load());
  }

  final BakePlanRepository _planRepository;
  final CatalogRepository _catalogRepository;
  late final StreamSubscription<void> _planSub;

  BakePlan? _plan;
  bool _hasError = false;
  bool _isWorking = false;
  int _loads = 0;

  List<BakePlanItem> get items => _plan?.items ?? const [];
  List<BakeSuggestion> get suggestions => _plan?.suggestions ?? const [];
  BakePlanShopping get shopping =>
      _plan?.shopping ?? const BakePlanShopping([]);
  bool get hasLoaded => _plan != null;
  @override
  bool get hasError => _hasError;
  bool get isWorking => _isWorking;

  Future<void> load() async {
    final current = ++_loads;
    _hasError = false;
    try {
      final plan = await runBusyFuture(_planRepository.getPlan());
      // Dos cambios seguidos: manda la última lectura.
      if (current != _loads) return;
      _plan = plan;
    } catch (_) {
      if (current != _loads) return;
      _hasError = true;
    }
    notifyListeners();
  }

  /// Ejecuta una sola acción a la vez para que un doble toque no agregue ni
  /// abra dos veces; devuelve `false` si falló.
  Future<bool> _run(Future<void> Function() action) async {
    if (_isWorking) return true;
    _isWorking = true;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    } finally {
      _isWorking = false;
      if (!disposed) notifyListeners();
    }
  }

  /// Todas las recetas, con la mejor versión de cada producto primero. Vacío
  /// hasta que [loadOptions] termina.
  List<VersionPricingOption>? _options;
  List<VersionPricingOption>? get options => _options;

  /// Deja [options] en `null` si otro toque ya abrió algo.
  Future<bool> loadOptions() {
    _options = null;
    return _run(() async {
      _options = await _catalogRepository.getAllVersionPricingOptions();
    });
  }

  Future<bool> add(List<BakePlanItemDraft> drafts) =>
      _run(() => _planRepository.addItems(drafts));

  Future<bool> update(BakePlanItem item, BakePlanItemDraft draft) =>
      _run(() => _planRepository.updateItem(item.id, draft));

  Future<bool> remove(BakePlanItem item) =>
      _run(() => _planRepository.removeItem(item.id));

  Future<bool> bake(BakePlanItem item) => _open(
    item,
    (draft, detail) => navigationService.navigateToBakeIngredientsView(
      draft: draft,
      previousBatchNumber: detail.previousBatchNumber,
      inheritedStages: detail.inheritedStagesFromPreviousBatch,
    ),
  );

  /// «Ya lo hice»: la anota terminada, sin horno.
  Future<bool> recordBatch(BakePlanItem item) => _open(
    item,
    (draft, _) => navigationService.navigateToRecordBatchView(draft: draft),
  );

  Future<bool> _open(
    BakePlanItem item,
    Future<dynamic>? Function(NewBatchDraft draft, RecipeVersionDetail detail)
    navigate,
  ) => _run(() async {
    final detail = await _catalogRepository.getVersionDetail(item.versionId);
    if (detail == null) throw StateError('Versión borrada: ${item.versionId}');
    unawaited(
      navigate(buildBatchDraftFromDetail(detail, planItem: item), detail),
    );
  });

  void openShopping() =>
      navigationService.navigateToShoppingListView(forPlan: true);

  void openProduct(String productId) =>
      navigationService.navigateToProductDetailView(productId: productId);

  void goBack() => navigationService.back();

  @override
  void dispose() {
    _planSub.cancel();
    super.dispose();
  }
}
