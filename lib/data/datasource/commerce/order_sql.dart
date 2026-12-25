import 'package:recetas/data/model/commerce/models.dart';
import 'package:sqflite/sqflite.dart';

/// Unidades en casa por producto: lo bueno de las tandas terminadas menos lo
/// vendido, llevado y perdido. Es el neto entre tandas, así que si se vendió de
/// más en una, lo descuenta de las otras.
Future<Map<String, int>> queryHomeStock(DatabaseExecutor db) async {
  final rows = await db.rawQuery('''
    SELECT
      p.id,
      COALESCE((
        SELECT SUM(qc.good_units) FROM quality_checks qc
        INNER JOIN batches b ON b.id = qc.batch_id
        WHERE b.product_id = p.id AND b.status = 'completed'
      ), 0)
      - COALESCE((
        SELECT SUM(units_sold) FROM sales WHERE product_id = p.id
      ), 0)
      - COALESCE((
        SELECT SUM(units_delivered) FROM deliveries WHERE product_id = p.id
      ), 0)
      + COALESCE((
        SELECT SUM(s.units_returned) FROM settlements s
        INNER JOIN deliveries d ON d.id = s.delivery_id
        WHERE d.product_id = p.id
      ), 0)
      - COALESCE((
        SELECT SUM(units_lost) FROM losses
        WHERE product_id = p.id AND selling_point_id IS NULL
      ), 0) AS available
    FROM products p
  ''');
  return {
    for (final row in rows)
      row['id']! as String: ((row['available']! as num).toInt()).clamp(
        0,
        1 << 31,
      ),
  };
}

/// Unidades por producto de las tandas en el horno o sin revisar, que todavía no
/// cuentan como unidades en casa.
Future<Map<String, int>> queryUnitsInProgress(DatabaseExecutor db) async {
  final rows = await db.rawQuery('''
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

/// Movimientos de los adelantos de encargos en `[fromMs, toMs)`.
///
/// Es lo único que hay que sumar a las ventas para que el bolsillo y la ganancia
/// cuadren: la venta de un encargo guarda el precio completo el día que se
/// entrega. Sale de las columnas del encargo, sin otra tabla que se desajuste.
Future<List<OrderMoneyMoveDto>> queryOrderMoneyMoves(
  DatabaseExecutor db, {
  required int fromMs,
  int? toMs,
}) async {
  final rows = await db.rawQuery(
    '''
    SELECT * FROM (
      SELECT id, customer_name, advance_cup, advance_method,
        'received' AS kind, advance_received_at AS at
      FROM orders WHERE advance_cup > 0
      UNION ALL
      SELECT id, customer_name, advance_cup, advance_method,
        CASE
          WHEN status = 'delivered' THEN 'applied'
          WHEN advance_kept = 1 THEN 'kept'
          ELSE 'returned'
        END, closed_at
      FROM orders WHERE advance_cup > 0 AND status <> 'pending'
    )
    WHERE at >= ? AND at < ?
    ORDER BY at
    ''',
    [fromMs, toMs ?? 1 << 62],
  );
  return rows.map(OrderMoneyMoveDto.fromMap).toList();
}
