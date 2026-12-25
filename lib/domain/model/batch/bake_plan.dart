import 'dart:math';

import 'package:recetas/domain/model/batch/bake_plan_shopping.dart';

/// Tamaños en que se hornea una receta, los mismos en el plan y en S22.
abstract final class BakeScale {
  static const List<double> options = [0.5, 1.0, 1.5, 2.0];

  static int unitsFor(int baseYield, double multiplier) =>
      (baseYield * multiplier).round().clamp(1, 9999);

  /// Horneadas que alcanzan para [units], subiendo a la media tanda siguiente.
  /// Ninguna pasa del mayor tamaño: tres tandas son una doble y una sencilla.
  static List<double> batchesFor({required int units, required int baseYield}) {
    if (units <= 0 || baseYield <= 0) return const [];
    final largest = (options.last * 2).round();
    var halves = (units * 2 + baseYield - 1) ~/ baseYield;
    final batches = <double>[];
    while (halves > 0) {
      batches.add(min(halves, largest) / 2);
      halves -= largest;
    }
    return batches;
  }
}

/// Algo que va a hornear una vez: una versión, qué tan grande y para qué día.
class BakePlanItem {
  const BakePlanItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.versionId,
    required this.versionCode,
    required this.baseYield,
    required this.multiplier,
    this.day,
  });

  final String id;
  final String productId;
  final String productName;
  final String versionId;
  final String versionCode;
  final int baseYield;
  final double multiplier;

  /// Siempre en UTC y sin hora, como `CustomerOrder.dueDay`; `null` si no eligió.
  final DateTime? day;

  int get units => BakeScale.unitsFor(baseYield, multiplier);

  BakePlanItemDraft toDraft() =>
      BakePlanItemDraft(versionId: versionId, multiplier: multiplier, day: day);
}

/// Datos para agregar algo al plan o cambiarlo.
class BakePlanItemDraft {
  const BakePlanItemDraft({
    required this.versionId,
    this.multiplier = 1.0,
    this.day,
  });

  final String versionId;
  final double multiplier;
  final DateTime? day;
}

/// Lo que falta hornear de un producto para los encargos y que el plan todavía
/// no cubre.
class BakeSuggestion {
  const BakeSuggestion({
    required this.productId,
    required this.productName,
    required this.missingUnits,
    required this.dueAt,
    this.versionId,
    this.baseYield = 0,
  });

  final String productId;
  final String productName;
  final int missingUnits;
  final DateTime dueAt;

  /// La mejor versión del producto; `null` si todavía no tiene receta.
  final String? versionId;
  final int baseYield;

  List<double> get batches =>
      BakeScale.batchesFor(units: missingUnits, baseYield: baseYield);

  double get totalMultiplier => batches.fold(0, (sum, b) => sum + b);

  int get units =>
      batches.fold(0, (sum, b) => sum + BakeScale.unitsFor(baseYield, b));

  List<BakePlanItemDraft> toDrafts() => [
    if (versionId case final versionId?)
      for (final multiplier in batches)
        BakePlanItemDraft(versionId: versionId, multiplier: multiplier),
  ];
}

/// El plan de «Voy a hornear» con lo que hay que comprar para hacerlo.
class BakePlan {
  const BakePlan({
    required this.items,
    required this.shopping,
    required this.suggestions,
  });

  final List<BakePlanItem> items;
  final BakePlanShopping shopping;
  final List<BakeSuggestion> suggestions;
}
