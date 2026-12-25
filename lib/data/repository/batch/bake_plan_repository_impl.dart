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
    final ingredients = <String, List<RecipeIngredient>>{};
    for (final versionId in {for (final item in items) item.versionId}) {
      final detail = await _catalog.getVersionDetail(versionId);
      ingredients[versionId] = detail?.ingredients ?? const [];
    }
    final supplies = await _catalog.getAllSupplies();
    return BakePlanShopping.calculate(
      recipes: [
        for (final item in items)
          (
            multiplier: item.multiplier,
            ingredients: ingredients[item.versionId]!,
          ),
      ],
      supplies: supplies,
      conversions: await _catalog.getConversionsBySupplyIds([
        for (final supply in supplies) supply.id,
      ]),
    );
  }

  Future<List<BakeSuggestion>> _suggestionsFor(List<BakePlanItem> items) async {
    // También lo que está en el horno: si no, al empezar una tanda del plan
    // volvería a pedir que la hornee.
    final covered = {...await _datasource.fetchUnitsInProgress()};
    for (final item in items) {
      covered.update(
        item.productId,
        (units) => units + item.units,
        ifAbsent: () => item.units,
      );
    }
    final needs = await _orders.getNeeds(alsoCovered: covered);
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
