import 'package:recetas/data/datasource/batch/bake_plan_datasource.dart';
import 'package:recetas/data/datasource/commerce/order_sql.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/model/batch/models.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';

/// Implementación SQLite de [BakePlanDt].
class BakePlanImplDt implements BakePlanDt {
  BakePlanImplDt(this._database);

  final LocalDatabaseDt _database;

  @override
  Future<List<BakePlanItemDto>> fetchItems() async {
    final rows = await _database.db.rawQuery('''
      SELECT i.*, rv.product_id, rv.code AS version_code, rv.expected_yield,
        p.name AS product_name
      FROM bake_plan_items i
      INNER JOIN recipe_versions rv ON rv.id = i.version_id
      INNER JOIN products p ON p.id = rv.product_id
      ORDER BY i.day IS NULL, i.day, i.created_at, i.rowid
    ''');
    return rows.map(BakePlanItemDto.fromMap).toList();
  }

  @override
  Future<void> insertItems(List<BakePlanItemDraftDto> drafts) async {
    drafts.forEach(_validate);
    final now = DateTime.now();
    await _database.transaction((txn) async {
      for (final (index, draft) in drafts.indexed) {
        await txn.insert('bake_plan_items', {
          'id': 'plan_${now.microsecondsSinceEpoch}_$index',
          'created_at': now.millisecondsSinceEpoch,
          ...draft.toMap(),
        });
      }
    });
  }

  @override
  Future<void> updateItem(String itemId, BakePlanItemDraftDto draft) async {
    _validate(draft);
    await _database.db.update(
      'bake_plan_items',
      draft.toMap(),
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  /// Un tamaño que S22 no ofrece no se podría hornear desde el plan.
  void _validate(BakePlanItemDraftDto draft) {
    if (!BakeScale.options.contains(draft.multiplier)) {
      throw ArgumentError.value(draft.multiplier, 'multiplier');
    }
  }

  @override
  Future<void> deleteItem(String itemId) => _database.db.delete(
    'bake_plan_items',
    where: 'id = ?',
    whereArgs: [itemId],
  );

  @override
  Future<Map<String, ProductMovementDto>> fetchMovements({
    required int sinceMs,
  }) async {
    final db = _database.db;
    // Llevar y traer de vuelta no cambia lo que queda: sigue sin venderse. Las
    // pérdidas en un lugar ya están en su cuadre.
    final lotRows = await db.rawQuery('''
      SELECT product_id, made_at,
        good_units - home_sold - home_lost - place_gone AS units_left,
        NULLIF(MAX(last_sale, last_loss, last_settlement), 0) AS last_sold_at
      FROM (
        SELECT b.product_id, qc.good_units,
          COALESCE(b.finished_baking_at, b.completed_at, qc.created_at)
            AS made_at,
          (SELECT COALESCE(SUM(units_sold), 0) FROM sales
            WHERE batch_id = b.id) AS home_sold,
          (SELECT COALESCE(MAX(sold_at), 0) FROM sales
            WHERE batch_id = b.id) AS last_sale,
          (SELECT COALESCE(SUM(units_lost), 0) FROM losses
            WHERE batch_id = b.id AND selling_point_id IS NULL) AS home_lost,
          (SELECT COALESCE(MAX(recorded_at), 0) FROM losses
            WHERE batch_id = b.id) AS last_loss,
          (SELECT COALESCE(SUM(s.units_sold + s.units_lost), 0)
            FROM settlements s
            INNER JOIN deliveries d ON d.id = s.delivery_id
            WHERE d.batch_id = b.id) AS place_gone,
          (SELECT COALESCE(MAX(s.settled_at), 0)
            FROM settlements s
            INNER JOIN deliveries d ON d.id = s.delivery_id
            WHERE d.batch_id = b.id) AS last_settlement
        FROM batches b
        INNER JOIN quality_checks qc ON qc.batch_id = b.id
        WHERE b.status = 'completed'
      )
    ''');
    final saleRows = await db.rawQuery(
      '''
      SELECT product_id, sale_group_id, units_sold, sold_at
      FROM sales
      WHERE sold_at >= ?
      UNION ALL
      SELECT d.product_id, NULL, s.units_sold, s.settled_at
      FROM settlements s
      INNER JOIN deliveries d ON d.id = s.delivery_id
      WHERE s.settled_at >= ? AND s.units_sold > 0
      ''',
      [sinceMs, sinceMs],
    );

    final lots = <String, List<BakedLotDto>>{};
    for (final row in lotRows) {
      lots
          .putIfAbsent(row['product_id']! as String, () => [])
          .add(BakedLotDto.fromMap(row));
    }
    final sales = <String, List<({int units, int atMs})>>{};
    for (final row in saleRows) {
      // Un encargo grande no dice cuánto se vende un día normal.
      if (CustomerOrder.idFromSaleGroup(row['sale_group_id'] as String?) !=
          null) {
        continue;
      }
      sales.putIfAbsent(row['product_id']! as String, () => []).add((
        units: (row['units_sold']! as num).toInt(),
        atMs: (row['sold_at']! as num).toInt(),
      ));
    }
    final inProgress = await queryUnitsInProgress(db);
    return {
      for (final id in {...lots.keys, ...sales.keys, ...inProgress.keys})
        id: ProductMovementDto(
          lots: lots[id] ?? const [],
          sales: sales[id] ?? const [],
          unitsInProgress: inProgress[id] ?? 0,
        ),
    };
  }
}
