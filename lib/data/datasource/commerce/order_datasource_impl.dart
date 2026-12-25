import 'package:recetas/data/datasource/commerce/commerce_datasource.dart';
import 'package:recetas/data/datasource/commerce/order_datasource.dart';
import 'package:recetas/data/datasource/commerce/order_sql.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/model/commerce/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:sqflite/sqflite.dart';

/// Implementación SQLite de [OrderDt]. La venta de cada entrega la escribe
/// [CommerceDt], con el mismo reparto por tandas que cualquier otra.
class OrderImplDt implements OrderDt {
  OrderImplDt(this._database, this._commerce);

  final LocalDatabaseDt _database;
  final CommerceDt _commerce;

  Future<List<CustomerOrderDto>> _load(
    DatabaseExecutor db, {
    required String where,
    List<Object?> args = const [],
    String? orderBy,
    int? limit,
  }) async {
    final rows = await db.query(
      'orders',
      where: where,
      whereArgs: args,
      orderBy: orderBy,
      limit: limit,
    );
    if (rows.isEmpty) return const [];
    final marks = List.filled(rows.length, '?').join(',');
    final lineRows = await db.rawQuery(
      '''
      SELECT l.*, p.name AS product_name
      FROM order_lines l
      INNER JOIN products p ON p.id = l.product_id
      WHERE l.order_id IN ($marks)
      ORDER BY l.sort_order
      ''',
      [for (final row in rows) row['id']],
    );
    final lines = <String, List<OrderLineDto>>{};
    for (final row in lineRows) {
      lines
          .putIfAbsent(row['order_id']! as String, () => [])
          .add(OrderLineDto.fromMap(row));
    }
    return [
      for (final row in rows)
        CustomerOrderDto.fromMap(row, lines[row['id']] ?? const []),
    ];
  }

  @override
  Future<List<CustomerOrderDto>> fetchPendingOrders() => _load(
    _database.db,
    where: "status = 'pending'",
    orderBy: 'due_day, COALESCE(due_minutes, 1440), created_at, id',
  );

  @override
  Future<List<CustomerOrderDto>> fetchFinishedOrders({required int limit}) =>
      _load(
        _database.db,
        where: "status <> 'pending'",
        orderBy: 'closed_at DESC',
        limit: limit,
      );

  @override
  Future<CustomerOrderDto?> fetchOrder(String orderId) =>
      _fetch(_database.db, orderId);

  Future<CustomerOrderDto?> _fetch(DatabaseExecutor db, String orderId) async =>
      (await _load(db, where: 'id = ?', args: [orderId])).firstOrNull;

  /// El encargo, solo si sigue por entregar. Evita entregar o cancelar dos
  /// veces el mismo.
  Future<CustomerOrderDto> _requirePending(
    DatabaseExecutor db,
    String orderId,
  ) async {
    final order = await _fetch(db, orderId);
    if (order == null || order.statusRaw != OrderStatus.pending.name) {
      throw StateError('El encargo $orderId no está por entregar.');
    }
    return order;
  }

  @override
  Future<Map<String, int>> fetchHomeStock() => queryHomeStock(_database.db);

  @override
  Future<Map<String, int>> fetchUnitsInProgress() =>
      queryUnitsInProgress(_database.db);

  @override
  Future<List<OrderCustomerDto>> fetchCustomers() async {
    // Con MAX, SQLite toma el contacto de la misma fila: el más reciente.
    final rows = await _database.db.rawQuery('''
      SELECT customer_name, contact, MAX(rowid)
      FROM orders
      GROUP BY customer_name COLLATE NOCASE
      ORDER BY MAX(rowid) DESC
      LIMIT 100
    ''');
    return [
      for (final row in rows)
        OrderCustomerDto(
          name: row['customer_name']! as String,
          contact: row['contact'] as String?,
        ),
    ];
  }

  @override
  Future<String> saveOrder(CustomerOrderDraftDto draft) async {
    if (draft.customerName.isEmpty ||
        draft.lines.isEmpty ||
        draft.lines.any((l) => l.units <= 0 || l.unitPriceCup <= 0) ||
        draft.advanceCup < 0 ||
        draft.advanceCup > draft.totalCup) {
      throw ArgumentError(
        'Encargo incompleto o con un adelanto mayor al total',
      );
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final orderId =
        draft.id ?? 'order_${DateTime.now().microsecondsSinceEpoch}';

    await _database.transaction((txn) async {
      final previous = draft.id == null
          ? null
          : await _requirePending(txn, orderId);
      final values = {
        'customer_name': draft.customerName,
        'contact': draft.contact,
        'note': draft.note,
        'due_day': draft.dueDayRaw,
        'due_minutes': draft.dueMinutes,
        'advance_cup': draft.advanceCup,
        'advance_method': draft.advanceMethodRaw,
        // Cambiar el monto corrige lo que ya entró: conserva su día.
        'advance_received_at': draft.advanceCup == 0
            ? null
            : previous?.advanceReceivedAtMs ?? nowMs,
        'updated_at': nowMs,
      };
      if (previous == null) {
        await txn.insert('orders', {
          'id': orderId,
          'status': OrderStatus.pending.name,
          'created_at': nowMs,
          ...values,
        });
      } else {
        await txn.update(
          'orders',
          values,
          where: 'id = ?',
          whereArgs: [orderId],
        );
        await txn.delete(
          'order_lines',
          where: 'order_id = ?',
          whereArgs: [orderId],
        );
      }
      for (final (index, line) in draft.lines.indexed) {
        await txn.insert('order_lines', {
          'id': '${orderId}_$index',
          'order_id': orderId,
          'product_id': line.productId,
          'units': line.units,
          'unit_price_cup': line.unitPriceCup,
          'sort_order': index,
        });
      }
    });
    return orderId;
  }

  @override
  Future<void> deliverOrder(
    String orderId, {
    required String paymentMethodRaw,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _database.transaction((txn) async {
      final order = await _requirePending(txn, orderId);

      // La venta normal deja vender de más; un encargo no: se avisa cuánto
      // falta para hornearlo o anotar la tanda.
      final stock = await queryHomeStock(txn);
      final needed = <String, int>{};
      final names = <String, String>{};
      for (final line in order.lines) {
        needed[line.productId] = (needed[line.productId] ?? 0) + line.units;
        names[line.productId] = line.productName;
      }
      final shortages = [
        for (final MapEntry(:key, :value) in needed.entries)
          if (value > (stock[key] ?? 0))
            OrderShortage(
              productId: key,
              productName: names[key]!,
              missing: value - (stock[key] ?? 0),
            ),
      ];
      if (shortages.isNotEmpty) throw OrderStockException(shortages);

      await _commerce.insertMixedSaleRows(
        txn,
        MixedSaleDraftDto(
          paymentMethodRaw: paymentMethodRaw,
          lines: [
            for (final line in order.lines)
              MixedSaleLineDraftDto(
                productId: line.productId,
                units: line.units,
                amountCup: line.amountCup,
              ),
          ],
        ),
        saleGroupId: CustomerOrder.saleGroupIdOf(orderId),
        soldAtMs: nowMs,
      );
      // Mismo instante que la venta: el adelanto se descuenta en el mismo
      // período en que ella suma el precio completo.
      await _close(txn, orderId, OrderStatus.delivered, nowMs);
    });
  }

  @override
  Future<void> cancelOrder(String orderId, {required bool keepAdvance}) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _database.transaction((txn) async {
      await _requirePending(txn, orderId);
      await _close(
        txn,
        orderId,
        OrderStatus.cancelled,
        nowMs,
        advanceKept: keepAdvance,
      );
    });
  }

  Future<void> _close(
    Transaction txn,
    String orderId,
    OrderStatus status,
    int nowMs, {
    bool advanceKept = false,
  }) => txn.update(
    'orders',
    {
      'status': status.name,
      'closed_at': nowMs,
      'advance_kept': advanceKept ? 1 : 0,
    },
    where: 'id = ?',
    whereArgs: [orderId],
  );

  @override
  Future<void> reopenOrder(String orderId) async {
    final order = await fetchOrder(orderId);
    if (order == null) return;
    if (order.statusRaw == OrderStatus.delivered.name) {
      // Borrar la venta devuelve las unidades y reabre el encargo.
      await _commerce.deleteSaleGroup(CustomerOrder.saleGroupIdOf(orderId));
      return;
    }
    await _database.db.update(
      'orders',
      {
        'status': OrderStatus.pending.name,
        'closed_at': null,
        'advance_kept': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: "id = ? AND status = 'cancelled'",
      whereArgs: [orderId],
    );
  }
}
