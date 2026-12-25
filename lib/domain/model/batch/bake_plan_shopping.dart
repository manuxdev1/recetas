import 'dart:math';

import 'package:recetas/domain/model/catalog/models.dart';

/// Lo que se come una receta del plan, a su tamaño.
typedef PlannedRecipe = ({
  double multiplier,
  List<RecipeIngredient> ingredients,
});

/// Todo lo que piden las recetas del plan, juntado por insumo y descontando una
/// sola vez lo que hay en casa.
class BakePlanShopping {
  const BakePlanShopping(this.supplies);

  factory BakePlanShopping.calculate({
    required List<PlannedRecipe> recipes,
    required List<Supply> supplies,
    Map<String, Map<String, double>> conversions = const {},
  }) {
    final amounts = <String, Map<String, double>>{};
    for (final recipe in recipes) {
      for (final ingredient in recipe.ingredients) {
        if (ingredient.quantity <= 0) continue;
        amounts
            .putIfAbsent(ingredient.supplyId, () => {})
            .update(
              ingredient.unit.trim(),
              (sum) => sum + ingredient.quantity * recipe.multiplier,
              ifAbsent: () => ingredient.quantity * recipe.multiplier,
            );
      }
    }
    final byId = {for (final supply in supplies) supply.id: supply};
    return BakePlanShopping([
      for (final MapEntry(:key, :value) in amounts.entries)
        if (byId[key] case final supply?)
          _need(supply, value, conversions[key]),
    ]);
  }

  /// Una falta menor (1 g o 1 ml) es ruido de las cuentas.
  static const double _negligible = 0.001;

  /// Se compran enteros; lo demás se pesa o se mide.
  static const Set<String> _wholeUnits = {'u', 'botella', 'paquete', 'g', 'ml'};

  static ShoppingListItem _need(
    Supply supply,
    Map<String, double> amounts,
    Map<String, double>? conversions,
  ) {
    final convertible = amounts.keys.every(
      (unit) => SupplyCostMath.isConvertible(
        recipeUnit: unit,
        buyUnit: supply.buyUnit,
        customConversions: conversions,
      ),
    );
    var needed = 0.0;
    if (convertible) {
      for (final MapEntry(key: unit, value: quantity) in amounts.entries) {
        needed += SupplyCostMath.quantityInBuyUnit(
          quantity: quantity,
          recipeUnit: unit,
          buyUnit: supply.buyUnit,
          customConversions: conversions,
        );
      }
    }
    final atHome = max(0.0, supply.stockQuantity);
    final missing = needed - atHome;
    final buyQty = missing <= _negligible
        ? 0.0
        : _ceil(
            missing,
            decimals: _wholeUnits.contains(supply.buyUnit.trim()) ? 0 : 2,
          );
    return ShoppingListItem(
      supplyId: supply.id,
      supplyName: supply.name,
      buyUnit: supply.buyUnit,
      currentStock: atHome,
      minStock: supply.minStock,
      neededQty: _ceil(needed, decimals: 2),
      recipeAmounts: convertible ? const {} : amounts,
      suggestedBuyQty: buyQty,
      unitPriceCup: supply.lastPriceCup,
      estimatedCostCup: (buyQty * supply.lastPriceCup).round(),
      isCritical: atHome <= 0,
    );
  }

  /// Redondea hacia arriba sin que el ruido de los decimales suba una cifra:
  /// 5,2 − 4,5 es 0,7000000000000002 y debe quedar en 0,7.
  static double _ceil(double value, {required int decimals}) {
    final scale = pow(10, decimals);
    return (value * scale - 1e-6).ceil() / scale;
  }

  /// Todos los insumos del plan, también los que ya están en casa.
  final List<ShoppingListItem> supplies;

  List<ShoppingListItem> get toBuy =>
      supplies.where((s) => s.suggestedBuyQty > 0).toList();

  /// Sin equivalencia entre la medida de la receta y la de compra: no se sabe
  /// cuánto falta.
  List<ShoppingListItem> get toReview =>
      supplies.where((s) => s.needsUnitReview).toList();

  int get costCup => supplies.fold(0, (sum, s) => sum + s.estimatedCostCup);

  int get unpricedCount => toBuy.where((s) => s.unitPriceCup <= 0).length;

  /// Se puede hornear todo sin comprar nada.
  bool get isReady => supplies.isNotEmpty && toBuy.isEmpty && toReview.isEmpty;
}
