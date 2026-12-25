import 'dart:async';

import 'package:recetas/data/datasource/batch/datasources.dart';
import 'package:recetas/data/model/batch/models.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';

/// Implementación de [BakePlanRepository]. Nada de lo que hay que comprar se
/// guarda: siempre sale del plan, las recetas y el almacén de ese momento.
class BakePlanRepositoryImpl implements BakePlanRepository {
  BakePlanRepositoryImpl(
    this._datasource,
    this._catalog,
    this._orders,
    BatchRepository batches,
  ) {
    _subs = [
      _catalog.watchChanges.listen((_) => _notifyChanged()),
      _orders.watchChanges.listen((_) => _notifyChanged()),
      batches.watchChanges.listen((_) => _notifyChanged()),
    ];
  }

  final BakePlanDt _datasource;
  final CatalogRepository _catalog;
  final OrderRepository _orders;
  late final List<StreamSubscription<void>> _subs;
  final StreamController<void> _changesController =
      StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get watchChanges => _changesController.stream;

  void _notifyChanged() {
    if (!_changesController.isClosed) _changesController.add(null);
  }

  @override
  Future<List<BakePlanItem>> getItems() async {
    final dtos = await _datasource.fetchItems();
    return dtos.map((e) => e.toDomain()).toList();
  }

  @override
  Future<BakePlan> getPlan() async {
    final items = await getItems();
    return BakePlan(
      items: items,
      shopping: await _shoppingFor(items),
      suggestions: await _suggestionsFor(items),
    );
  }

  Future<BakePlanShopping> _shoppingFor(List<BakePlanItem> items) async {
    if (items.isEmpty) return const BakePlanShopping([]);
    final supplies = await _catalog.getAllSupplies();
    return BakePlanShopping.calculate(
      recipes: await _recipesOf(items),
      supplies: supplies,
      conversions: await _conversionsOf(supplies),
    );
  }

  Future<List<PlannedRecipe>> _recipesOf(List<BakePlanItem> items) async {
    final ingredients = {
      for (final versionId in {for (final item in items) item.versionId})
        versionId: await _ingredientsOf(versionId),
    };
    return [
      for (final item in items)
        (
          multiplier: item.multiplier,
          ingredients: ingredients[item.versionId]!,
        ),
    ];
  }

  Future<List<RecipeIngredient>> _ingredientsOf(String versionId) async =>
      (await _catalog.getVersionDetail(versionId))?.ingredients ?? const [];

  Future<Map<String, Map<String, double>>> _conversionsOf(
    List<Supply> supplies,
  ) => _catalog.getConversionsBySupplyIds([for (final s in supplies) s.id]);

  @override
  Future<BakeAdvice> getAdvice() async {
    final now = DateTime.now();
    final items = await getItems();
    final planned = _plannedUnits(items);
    final movements = await _datasource.fetchMovements(
      sinceMs: now.subtract(BakeAdvice.salesWindow).millisecondsSinceEpoch,
    );
    // La primera de cada producto es la mejor o, si no hay, la más reciente.
    final versions = <String, VersionPricingOption>{};
    for (final option in await _catalog.getAllVersionPricingOptions()) {
      versions.putIfAbsent(option.productId, () => option);
    }
    final candidates = <BakeCandidate>[];
    for (final stock in await _catalog.getProductsWithHomeStock()) {
      final id = stock.product.id;
      final version = versions[id];
      candidates.add(
        BakeCandidate(
          stock: stock,
          movement: movements[id]?.toDomain() ?? const ProductMovement(),
          version: version,
          ingredients: version == null
              ? const []
              : await _ingredientsOf(version.versionId),
          plannedUnits: planned[id] ?? 0,
        ),
      );
    }
    final supplies = await _catalog.getAllSupplies();
    return BakeAdvice.calculate(
      now: now,
      candidates: candidates,
      orders: await _orders.getPendingOrders(),
      planned: await _recipesOf(items),
      supplies: supplies,
      conversions: await _conversionsOf(supplies),
    );
  }

  Map<String, int> _plannedUnits(List<BakePlanItem> items) {
    final units = <String, int>{};
    for (final item in items) {
      units[item.productId] = (units[item.productId] ?? 0) + item.units;
    }
    return units;
  }

  Future<List<BakeSuggestion>> _suggestionsFor(List<BakePlanItem> items) async {
    final needs = await _orders.getNeeds(alsoCovered: _plannedUnits(items));
    final suggestions = <BakeSuggestion>[];
    for (final need in needs.toBake) {
      // La primera es la mejor o, si no hay, la más reciente.
      final version = (await _catalog.getVersionsForProduct(
        need.productId,
      )).firstOrNull;
      suggestions.add(
        BakeSuggestion(
          productId: need.productId,
          productName: need.productName,
          missingUnits: need.units,
          dueAt: need.earliestDueAt,
          versionId: version?.id,
          baseYield: version?.expectedYield ?? 0,
        ),
      );
    }
    return suggestions;
  }

  @override
  Future<void> addItems(List<BakePlanItemDraft> drafts) async {
    await _datasource.insertItems([
      for (final draft in drafts) BakePlanItemDraftDto.fromDomain(draft),
    ]);
    _notifyChanged();
  }

  @override
  Future<void> updateItem(String itemId, BakePlanItemDraft draft) async {
    await _datasource.updateItem(
      itemId,
      BakePlanItemDraftDto.fromDomain(draft),
    );
    _notifyChanged();
  }

  @override
  Future<void> removeItem(String itemId) async {
    await _datasource.deleteItem(itemId);
    _notifyChanged();
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _changesController.close();
  }
}
