import 'package:recetas/domain/model/batch/models.dart';

/// Lo que queda de una tanda terminada y cuándo se movió por última vez.
class BakedLotDto {
  const BakedLotDto({
    required this.units,
    required this.madeAtMs,
    this.lastSoldAtMs,
  });

  factory BakedLotDto.fromMap(Map<String, Object?> map) => BakedLotDto(
    units: (map['units_left']! as num).toInt(),
    madeAtMs: (map['made_at']! as num).toInt(),
    lastSoldAtMs: (map['last_sold_at'] as num?)?.toInt(),
  );

  final int units;
  final int madeAtMs;
  final int? lastSoldAtMs;

  BakedLot toDomain() => BakedLot(
    units: units,
    madeAt: DateTime.fromMillisecondsSinceEpoch(madeAtMs),
    lastSoldAt: lastSoldAtMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lastSoldAtMs!),
  );
}

/// Tandas, ventas recientes y unidades en curso de un producto.
class ProductMovementDto {
  const ProductMovementDto({
    this.lots = const [],
    this.sales = const [],
    this.unitsInProgress = 0,
  });

  final List<BakedLotDto> lots;
  final List<({int units, int atMs})> sales;
  final int unitsInProgress;

  ProductMovement toDomain() => ProductMovement(
    lots: [for (final lot in lots) lot.toDomain()],
    sales: [
      for (final sale in sales)
        (units: sale.units, at: DateTime.fromMillisecondsSinceEpoch(sale.atMs)),
    ],
    unitsInProgress: unitsInProgress,
  );
}
