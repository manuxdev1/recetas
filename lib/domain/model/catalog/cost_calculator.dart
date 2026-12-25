import 'package:recetas/domain/model/catalog/unit_converter.dart';

/// Fórmulas puras y consistentes para conversión de insumos, costo por tanda y redondeo.
abstract final class SupplyCostMath {
  /// Factor multiplicador para convertir una cantidad en [recipeUnit] a [buyUnit],
  /// priorizando equivalencias personalizadas del insumo (`unitsPerBuyUnit`) y
  /// cayendo a [UnitConverter] cuando no hay una personalizada.
  static double toBuyUnitFactor({
    required String recipeUnit,
    required String buyUnit,
    Map<String, double>? customConversions,
  }) {
    final normRecipe = recipeUnit.trim();
    final normBuy = buyUnit.trim();
    if (normRecipe == normBuy) return 1.0;

    final custom = _customUnitsPerBuyUnit(normRecipe, customConversions);
    if (custom != null) return 1.0 / custom;

    return UnitConverter.toBuyUnitFactor(
      recipeUnit: normRecipe,
      buyUnit: normBuy,
    );
  }

  static double? _customUnitsPerBuyUnit(
    String recipeUnit,
    Map<String, double>? customConversions,
  ) {
    if (customConversions == null) return null;
    final direct = customConversions[recipeUnit];
    if (direct != null && direct > 0) return direct;
    final lowerRecipe = recipeUnit.toLowerCase();
    for (final entry in customConversions.entries) {
      if (entry.key.trim().toLowerCase() == lowerRecipe && entry.value > 0) {
        return entry.value;
      }
    }
    return null;
  }

  /// Indica si [toBuyUnitFactor] sabe pasar [recipeUnit] a [buyUnit]. Cuando no
  /// sabe devuelve 1, y 400 g de algo que se compra por L contarían como 400 L.
  /// Una botella solo vale con equivalencia propia: la tabla supone 750 ml y la
  /// de vainilla puede traer 400.
  static bool isConvertible({
    required String recipeUnit,
    required String buyUnit,
    Map<String, double>? customConversions,
  }) {
    final recipe = recipeUnit.trim();
    final buy = buyUnit.trim();
    return recipe == buy ||
        _customUnitsPerBuyUnit(recipe, customConversions) != null ||
        (recipe != 'botella' &&
            buy != 'botella' &&
            // Ningún par distinto de la tabla vale 1.
            UnitConverter.toBuyUnitFactor(recipeUnit: recipe, buyUnit: buy) !=
                1.0);
  }

  /// Convierte [quantity] en [recipeUnit] a cantidad equivalente en [buyUnit].
  static double quantityInBuyUnit({
    required double quantity,
    required String recipeUnit,
    required String buyUnit,
    Map<String, double>? customConversions,
  }) {
    final factor = toBuyUnitFactor(
      recipeUnit: recipeUnit,
      buyUnit: buyUnit,
      customConversions: customConversions,
    );
    return quantity * factor;
  }

  /// Calcula el costo en CUP (redondeado al entero más cercano) de [quantity]
  /// en [recipeUnit] dado el precio por [buyUnit].
  static int lineCostCup({
    required double quantity,
    required String recipeUnit,
    required String buyUnit,
    required int buyUnitPriceCup,
    Map<String, double>? customConversions,
  }) {
    final qtyInBuy = quantityInBuyUnit(
      quantity: quantity,
      recipeUnit: recipeUnit,
      buyUnit: buyUnit,
      customConversions: customConversions,
    );
    return (qtyInBuy * buyUnitPriceCup).round();
  }
}

/// Fórmulas de costo proporcional de tandas para evitar derivas por redondeo unitario.
abstract final class BatchCostMath {
  /// Costo unitario redondeado solo para mostrar en pantalla (`unitCostCup`).
  static int unitCostCup({required int totalCostCup, required int goodUnits}) {
    if (goodUnits <= 0 || totalCostCup <= 0) return 0;
    return (totalCostCup / goodUnits).round();
  }

  /// Costo proporcional exacto de [units] unidades sobre una tanda de [totalCostCup]
  /// repartida entre [goodUnits] unidades buenas (`round(units * total / good)`).
  static int proportionalCostCup({
    required int units,
    required int totalCostCup,
    required int goodUnits,
  }) {
    if (units <= 0 || goodUnits <= 0 || totalCostCup <= 0) return 0;
    return ((units * totalCostCup) / goodUnits).round();
  }
}

/// Fórmulas de redondeo de precios de venta a múltiplos de 5 CUP.
abstract final class PriceMath {
  /// Redondea al múltiplo de 5 CUP más cercano (mínimo 5 CUP).
  static int roundToFiveNearest(int value) {
    if (value <= 5) return 5;
    return ((value + 2) ~/ 5) * 5;
  }

  /// Redondea hacia arriba al siguiente múltiplo de 5 CUP (`>= value`, mínimo 5 CUP).
  static int roundToFiveCeil(int value) {
    if (value <= 5) return 5;
    return ((value + 4) ~/ 5) * 5;
  }
}

/// El valor de su trabajo. Es una lectura aparte: nunca entra en el costo, la
/// Ganancia ni el Bolsillo, porque ese dinero no salió de ningún lado.
abstract final class WorkTimeMath {
  /// Lo que deja cada hora de trabajo; `null` si falta la ganancia o el tiempo.
  static int? perHourCup({required int? profitCup, required int? minutes}) =>
      profitCup == null || minutes == null || minutes <= 0
      ? null
      : (profitCup * 60 / minutes).round();

  /// El menor precio, en múltiplos de 5, con el que la tanda paga los gastos y
  /// las horas de trabajo.
  static int minUnitPriceCup({
    required int batchCostCup,
    required int minutes,
    required int hourlyValueCup,
    required int units,
  }) {
    // En enteros: con decimales, un 45 justo podría subir a 50.
    final sixtieths = batchCostCup * 60 + hourlyValueCup * minutes;
    final perUnit = 60 * units;
    return PriceMath.roundToFiveCeil((sixtieths + perUnit - 1) ~/ perUnit);
  }
}
