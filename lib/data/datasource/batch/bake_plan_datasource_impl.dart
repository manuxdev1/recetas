import 'package:recetas/data/datasource/batch/bake_plan_datasource.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/model/batch/models.dart';
import 'package:recetas/domain/model/batch/models.dart';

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
  Future<Map<String, int>> fetchUnitsInProgress() async {
    final rows = await _database.db.rawQuery('''
      SELECT product_id, SUM(expected_units) AS units
      FROM batches
      WHERE status IN ('baking', 'pending_qc')
      GROUP BY product_id
    ''');
    return {
      for (final row in rows)
        row['product_id']! as String: (row['units']! as num).toInt(),
    };
  }
}
