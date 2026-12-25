import 'package:recetas/domain/model/batch/models.dart';

/// Fila de `bake_plan_items` con el producto y la versión a los que apunta.
class BakePlanItemDto {
  const BakePlanItemDto({
    required this.id,
    required this.productId,
    required this.productName,
    required this.versionId,
    required this.versionCode,
    required this.baseYield,
    required this.multiplier,
    this.dayRaw,
  });

  factory BakePlanItemDto.fromMap(Map<String, Object?> map) => BakePlanItemDto(
    id: map['id']! as String,
    productId: map['product_id']! as String,
    productName: map['product_name']! as String,
    versionId: map['version_id']! as String,
    versionCode: map['version_code']! as String,
    baseYield: (map['expected_yield']! as num).toInt(),
    multiplier: (map['multiplier']! as num).toDouble(),
    dayRaw: map['day'] as String?,
  );

  final String id;
  final String productId;
  final String productName;
  final String versionId;
  final String versionCode;
  final int baseYield;
  final double multiplier;
  final String? dayRaw;

  BakePlanItem toDomain() => BakePlanItem(
    id: id,
    productId: productId,
    productName: productName,
    versionId: versionId,
    versionCode: versionCode,
    baseYield: baseYield,
    multiplier: multiplier,
    day: dayRaw == null ? null : DateTime.parse('${dayRaw}T00:00:00Z'),
  );
}

/// Datos para agregar una horneada al plan o cambiarla.
class BakePlanItemDraftDto {
  const BakePlanItemDraftDto({
    required this.versionId,
    required this.multiplier,
    this.dayRaw,
  });

  factory BakePlanItemDraftDto.fromDomain(BakePlanItemDraft draft) {
    final day = draft.day;
    return BakePlanItemDraftDto(
      versionId: draft.versionId,
      multiplier: draft.multiplier,
      dayRaw: day == null
          ? null
          : DateTime.utc(
              day.year,
              day.month,
              day.day,
            ).toIso8601String().split('T')[0],
    );
  }

  final String versionId;
  final double multiplier;
  final String? dayRaw;

  Map<String, Object?> toMap() => {
    'version_id': versionId,
    'multiplier': multiplier,
    'day': dayRaw,
  };
}
