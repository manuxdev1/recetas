import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/device/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/device/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de S54 "Para comprar": lo que está bajo el mínimo o lo que falta
/// para «Voy a hornear». Permite copiar la lista o ir anotando compras en serie
/// en S53.
class ShoppingListViewModel extends BaseViewModel with NavigatorMixin {
  ShoppingListViewModel(
    this._catalogRepository,
    this._notificationsRepository,
    this._planRepository,
  ) {
    // También avisa cuando cambian los insumos.
    _planSub = _planRepository.watchChanges.listen((_) => load());
  }

  final CatalogRepository _catalogRepository;
  final NotificationsRepository _notificationsRepository;
  final BakePlanRepository _planRepository;
  StreamSubscription<void>? _planSub;

  List<ShoppingListItem> _belowMinimum = const [];
  BakePlan? _plan;
  Map<String, PlacePrice> _cheapestPlaces = const {};
  bool _openedFromPlan = false;
  bool _wantsPlan = false;
  final Set<String> _selectedIds = <String>{};
  bool _hasLoaded = false;
  bool _hasError = false;

  /// Llegó desde el plan: volver atrás ya lo lleva a él.
  bool get openedFromPlan => _openedFromPlan;
  int get plannedCount => _plan?.items.length ?? 0;

  /// Muestra lo del plan; sin plan solo existe la lista por el mínimo.
  bool get showsPlan => _wantsPlan && plannedCount > 0;

  /// Lo que hay que comprar, y por eso se puede marcar.
  List<ShoppingListItem> get items =>
      showsPlan ? _plan!.shopping.toBuy : _belowMinimum;

  /// Del plan, lo que no se sabe cuánto falta.
  List<ShoppingListItem> get toReview =>
      showsPlan ? _plan!.shopping.toReview : const [];

  /// Del plan, lo que ya alcanza con lo que hay.
  List<ShoppingListItem> get covered => showsPlan
      ? _plan!.shopping.supplies
            .where((s) => s.suggestedBuyQty <= 0 && !s.needsUnitReview)
            .toList()
      : const [];

  /// Dónde está más barato ese insumo; `null` si no se sabe.
  PlacePrice? cheapestPlaceOf(String supplyId) => _cheapestPlaces[supplyId];

  Set<String> get selectedIds => _selectedIds;
  bool get hasLoaded => _hasLoaded;
  @override
  bool get hasError => _hasError;
  int get selectedCount => _selectedIds.length;

  /// Lo marcado, o todo si no marcó nada: es lo que suma el total.
  Iterable<ShoppingListItem> get _counted => _selectedIds.isEmpty
      ? items
      : items.where((i) => _selectedIds.contains(i.supplyId));

  int get selectedEstimatedCostCup =>
      _counted.fold<int>(0, (sum, item) => sum + item.estimatedCostCup);

  /// Los que no tienen precio y por eso no entran en el total.
  int get unpricedCount => _counted.where((i) => i.unitPriceCup <= 0).length;

  Future<void> init({bool forPlan = false}) {
    _openedFromPlan = forPlan;
    _wantsPlan = forPlan;
    return load();
  }

  void showPlan(bool next) {
    if (_wantsPlan == next) return;
    _wantsPlan = next;
    // Lo marcado era de la otra lista, con otras cantidades.
    _selectedIds.clear();
    notifyListeners();
  }

  Future<void> load() async {
    _hasError = false;
    notifyListeners();
    try {
      final (belowMinimum, plan, cheapestPlaces) = await runBusyFuture(
        (
          _catalogRepository.getShoppingList(),
          _planRepository.getPlan(),
          _catalogRepository.getCheapestPlaces(),
        ).wait,
        busyObject: 'shopping_list_load',
      );
      _belowMinimum = belowMinimum;
      _plan = plan;
      _cheapestPlaces = cheapestPlaces;
      final availableIds = items.map((e) => e.supplyId).toSet();
      if (!_hasLoaded) {
        // Inicia sin marcar para mostrar tarjetas listas para tachar al tocar.
        _selectedIds.clear();
      } else {
        _selectedIds.removeWhere((id) => !availableIds.contains(id));
      }
      _hasLoaded = true;
    } catch (_) {
      _hasError = true;
    }
    notifyListeners();
  }

  bool isSelected(String supplyId) => _selectedIds.contains(supplyId);

  void toggleItem(String supplyId) {
    if (_selectedIds.contains(supplyId)) {
      _selectedIds.remove(supplyId);
    } else {
      _selectedIds.add(supplyId);
    }
    unawaited(_notificationsRepository.playSound(BakerySound.doughPop));
    notifyListeners();
  }

  /// Lo que se copia: lo marcado, o todo. [review] dice qué hacer con lo que no
  /// se sabe cuánto falta.
  String buildShareText({
    required String header,
    required String review,
    required String locale,
  }) {
    // Lo del plan es exacto; lo del mínimo es una sugerencia.
    final about = showsPlan ? '' : '~';
    final buffer = StringBuffer(header);
    for (final item in _counted) {
      final buyStr = QuantityFormat.decimal(
        item.suggestedBuyQty,
        locale: locale,
      );
      buffer.writeln();
      buffer.write('• ${item.supplyName}: $about$buyStr ${item.buyUnit}');
      final cheapest = _cheapestPlaces[item.supplyId];
      if (cheapest != null) buffer.write(' (${cheapest.place})');
    }
    if (_selectedIds.isEmpty) {
      for (final item in toReview) {
        buffer.writeln();
        buffer.write('• ${item.supplyName}: $review');
      }
    }
    return buffer.toString();
  }

  Future<void> startBuyingSelected() async {
    if (_selectedIds.isEmpty) return;
    final selected = _counted.toList();
    final queue = [for (final item in selected) item.supplyId];
    await navigationService.navigateToQuickPurchaseView(
      initialSupplyId: queue.first,
      queuedSupplyIds: queue,
      plannedQuantities: showsPlan
          ? {for (final item in selected) item.supplyId: item.suggestedBuyQty}
          : null,
    );
  }

  /// Para que le ponga la equivalencia que falta.
  void editSupply(String supplyId) =>
      navigationService.navigateToSupplyEditorView(supplyId: supplyId);

  void openPlan() => navigationService.navigateToBakePlanView();

  void goBack() => navigationService.back();

  @override
  void dispose() {
    _planSub?.cancel();
    super.dispose();
  }
}
