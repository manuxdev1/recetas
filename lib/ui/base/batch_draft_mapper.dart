import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// Construye un [NewBatchDraft] listo para S22 desde el detalle completo de una
/// versión; con [planItem], a su tamaño y para sacarlo del plan al hornearlo.
NewBatchDraft buildBatchDraftFromDetail(
  RecipeVersionDetail detail, {
  BakePlanItem? planItem,
}) {
  return NewBatchDraft(
    productId: detail.product.id,
    productName: detail.product.name,
    versionId: detail.summary.id,
    versionCode: detail.summary.code,
    versionTitle: detail.summary.title,
    batchNumber: detail.nextBatchNumber,
    multiplier: planItem?.multiplier ?? 1.0,
    baseYield: detail.summary.expectedYield,
    expectedUnits: planItem?.units ?? detail.summary.expectedYield,
    ingredients: detail.ingredients
        .map(
          (i) => DraftIngredientLine(
            supplyId: i.supplyId,
            supplyName: i.supplyName,
            baseQuantity: i.quantity,
            unit: i.unit,
            buyUnit: i.buyUnit,
            conversionFactorToBuyUnit: i.conversionFactorToBuyUnit,
            defaultPriceCup: i.lastPriceCup,
            unitPriceCup: i.lastPriceCup,
          ),
        )
        .toList(),
    stages: detail.stages,
    extraCosts: const [],
    planItemId: planItem?.id,
  );
}
