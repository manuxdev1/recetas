import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/dashboard/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/dashboard/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _pol = 'prod_polvorones';

typedef _Money = ({int pocket, int profit});

void main() {
  late OrderRepository orders;
  late CommerceRepository commerce;
  late DashboardRepository dashboard;
  late Database db;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await getIt<OnboardingRepository>().startWithSampleData();
    orders = getIt<OrderRepository>();
    commerce = getIt<CommerceRepository>();
    dashboard = getIt<DashboardRepository>();
    db = getIt<LocalDatabaseDt>().db;
  });

  tearDown(resetDI);

  final today = DateTime.now();
  DateTime day(int offset) =>
      DateTime.utc(today.year, today.month, today.day + offset);

  CustomerOrderDraft draft({
    String? id,
    String name = 'María',
    int units = 10,
    int price = 120,
    int advance = 0,
    int dueIn = 1,
    List<OrderLine>? lines,
  }) => CustomerOrderDraft(
    id: id,
    customerName: name,
    dueDay: day(dueIn),
    dueMinutes: 15 * 60,
    lines:
        lines ??
        [OrderLine(productId: _pol, units: units, unitPriceCup: price)],
    advanceCup: advance,
  );

  Future<int> homeStock([String productId = _pol]) async =>
      (await getIt<CatalogRepository>().getProductsWithHomeStock())
          .firstWhere((p) => p.product.id == productId)
          .availableAtHome;

  Future<List<Map<String, Object?>>> orderSales(String id) => db.query(
    'sales',
    where: 'sale_group_id = ?',
    whereArgs: [CustomerOrder.saleGroupIdOf(id)],
  );

  Future<_Money> home(DashboardPeriod period) async {
    final s = await dashboard.loadSnapshot(period);
    return (pocket: s.pocketCup, profit: s.realProfitCup);
  }

  Future<_Money> report(ReportPeriod period) async {
    final r = await dashboard.loadReports(period);
    // El desglose siempre suma lo mismo que el total.
    for (final rows in [r.byProduct, r.byPlace]) {
      expect(rows.fold(0, (s, e) => s + e.profitCup), r.realProfitCup);
    }
    return (pocket: r.pocketCup, profit: r.realProfitCup);
  }

  Future<_Money> sales(SalesFeedPeriod period) async {
    final s = await commerce.getSalesOverview(period);
    return (pocket: s.moneyInCup, profit: s.profitCup);
  }

  /// Todas las pantallas con dinero. Inicio, Reportes y Ventas usan ventanas de
  /// 7 y 30 días hacia atrás.
  Future<Map<String, _Money>> allMoney() async => {
    'hoy': await sales(SalesFeedPeriod.today),
    'ventas 7': await sales(SalesFeedPeriod.week),
    'inicio 7': await home(DashboardPeriod.week),
    'inicio 30': await home(DashboardPeriod.month),
    'reportes 7': await report(ReportPeriod.week),
    'reportes 30': await report(ReportPeriod.month),
    'reportes anterior': await report(ReportPeriod.previousMonth),
  };

  Map<String, _Money> change(
    Map<String, _Money> before,
    Map<String, _Money> after,
  ) => {
    for (final key in before.keys)
      key: (
        pocket: after[key]!.pocket - before[key]!.pocket,
        profit: after[key]!.profit - before[key]!.profit,
      ),
  };

  int msAgo(int days) =>
      today.subtract(Duration(days: days, minutes: 1)).millisecondsSinceEpoch;

  Future<void> moveAdvance(String id, int daysAgo) => db.update(
    'orders',
    {'advance_received_at': msAgo(daysAgo)},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> moveClosing(String id, int daysAgo) async {
    await db.update(
      'orders',
      {'closed_at': msAgo(daysAgo)},
      where: 'id = ?',
      whereArgs: [id],
    );
    await db.update(
      'sales',
      {'sold_at': msAgo(daysAgo)},
      where: 'sale_group_id = ?',
      whereArgs: [CustomerOrder.saleGroupIdOf(id)],
    );
  }

  Future<void> bake(int units) async {
    final catalog = getIt<CatalogRepository>();
    final version = (await catalog.getVersionsForProduct(_pol)).first;
    final detail = (await catalog.getVersionDetail(version.id))!;
    await getIt<BatchRepository>().recordCompletedBatch(
      buildBatchDraftFromDetail(detail),
      goodUnits: units,
    );
  }

  group('guardar', () {
    test('crea, cambia y conserva el día del adelanto', () async {
      final id = await orders.saveOrder(draft(advance: 500));
      await moveAdvance(id, 3);
      final created = (await orders.getOrder(id))!;
      expect(created.customerName, 'María');
      expect(created.dueDay, day(1));
      expect(created.dueMinutes, 15 * 60);
      expect(created.lines.single.productName, 'Polvorones');
      expect((created.totalCup, created.remainingCup), (1200, 700));
      expect(created.status, OrderStatus.pending);

      await orders.saveOrder(
        draft(id: id, name: ' Ana ', units: 20, advance: 600, dueIn: 4),
      );
      final changed = (await orders.getOrder(id))!;
      expect((changed.customerName, changed.totalCup), ('Ana', 2400));
      expect(changed.dueDay, day(4));
      expect(changed.advanceReceivedAt, created.advanceReceivedAt);
      expect((await orders.getPendingOrders()).single.id, id);

      await orders.saveOrder(draft(id: id));
      expect((await orders.getOrder(id))!.advanceReceivedAt, isNull);
    });

    test('rechaza lo que dejaría el dinero mal', () async {
      for (final bad in [
        draft(name: '  '),
        draft(lines: []),
        draft(units: 0),
        draft(price: 0),
        draft(advance: 1201),
        draft(advance: -1),
      ]) {
        await expectLater(orders.saveOrder(bad), throwsArgumentError);
      }
      expect(await orders.getPendingOrders(), isEmpty);
    });

    test('ordena por fecha y sugiere clientes sin repetir', () async {
      await orders.saveOrder(draft(name: 'Tarde', dueIn: 9));
      await orders.saveOrder(draft(name: 'ana', dueIn: 2));
      await orders.saveOrder(
        CustomerOrderDraft(
          customerName: 'Ana',
          contact: '5555 1234',
          dueDay: day(2),
          lines: draft().lines,
        ),
      );
      expect((await orders.getPendingOrders()).map((o) => o.customerName), [
        'ana',
        'Ana',
        'Tarde',
      ]);
      final customers = await orders.getCustomers();
      expect(customers.map((c) => c.name.toLowerCase()), ['ana', 'tarde']);
    });

    test('no deja borrar un producto con encargos', () async {
      await orders.saveOrder(draft());
      await expectLater(
        db.delete('products', where: 'id = ?', whereArgs: [_pol]),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('entregar', () {
    test('es una venta normal: baja lo de casa y reparte por tandas', () async {
      final before = await homeStock();
      await bake(5);
      final id = await orders.saveOrder(draft(units: before + 5));
      await orders.deliverOrder(id, paymentMethod: PaymentMethod.transfer);
      expect(await homeStock(), 0);
      final rows = await orderSales(id);
      expect(rows.map((r) => r['batch_id']).toSet().length, greaterThan(1));
      expect(
        rows.fold(0, (s, r) => s + (r['total_amount_cup']! as int)),
        (before + 5) * 120,
      );
      expect(rows.map((r) => r['payment_method']).toSet(), {'transfer'});
      final order = (await orders.getOrder(id))!;
      expect(order.status, OrderStatus.delivered);
      expect(order.closedAt!.millisecondsSinceEpoch, rows.first['sold_at']);
      expect((await orders.getFinishedOrders()).single.id, id);
    });

    test(
      'sin unidades suficientes dice cuántas faltan y no toca nada',
      () async {
        final stock = await homeStock();
        final id = await orders.saveOrder(draft(units: stock + 7));
        await expectLater(
          orders.deliverOrder(id),
          throwsA(
            isA<OrderStockException>().having(
              (e) =>
                  (e.shortages.single.productName, e.shortages.single.missing),
              'faltan',
              ('Polvorones', 7),
            ),
          ),
        );
        expect(await homeStock(), stock);
        expect(await orderSales(id), isEmpty);
        expect((await orders.getOrder(id))!.isPending, isTrue);

        await bake(7);
        await orders.deliverOrder(id);
        expect(await homeStock(), 0);
      },
    );

    test('el mismo producto en dos líneas se cuenta junto', () async {
      final stock = await homeStock();
      final id = await orders.saveOrder(
        draft(
          lines: [
            OrderLine(productId: _pol, units: stock, unitPriceCup: 120),
            const OrderLine(productId: _pol, units: 1, unitPriceCup: 100),
          ],
        ),
      );
      await expectLater(
        orders.deliverOrder(id),
        throwsA(isA<OrderStockException>()),
      );
    });

    test('si antes se vendió de más, no hay unidades fantasma', () async {
      final stock = await homeStock();
      await commerce.recordQuickSale(
        QuickSaleDraft(
          productId: _pol,
          totalUnits: stock + 10,
          totalAmountCup: 1000,
          paymentMethod: PaymentMethod.cash,
        ),
      );
      await bake(15);
      expect(await homeStock(), 5);
      final id = await orders.saveOrder(draft(units: 6));
      await expectLater(
        orders.deliverOrder(id),
        throwsA(isA<OrderStockException>()),
      );
      expect((await orders.getNeeds()).toBake.single.units, 1);
    });

    test('no se entrega ni se cancela dos veces', () async {
      final id = await orders.saveOrder(draft());
      await orders.deliverOrder(id);
      await expectLater(orders.deliverOrder(id), throwsStateError);
      await expectLater(
        orders.cancelOrder(id, keepAdvance: false),
        throwsStateError,
      );
      await expectLater(orders.saveOrder(draft(id: id)), throwsStateError);
      expect(
        (await orderSales(id)).fold(0, (s, r) => s + (r['units_sold']! as int)),
        10,
      );
    });
  });

  group('el dinero cuenta una sola vez', () {
    const total = 1200;
    const windows = [
      'hoy',
      'ventas 7',
      'inicio 7',
      'inicio 30',
      'reportes 7',
      'reportes 30',
      'reportes anterior',
    ];
    // Ventanas que ven algo ocurrido hace esos días.
    Set<String> seeing(int daysAgo) => {
      if (daysAgo == 0) 'hoy',
      if (daysAgo < 7) ...{'ventas 7', 'inicio 7', 'reportes 7'},
      if (daysAgo < 30) ...{'inicio 30', 'reportes 30'},
      if (daysAgo >= 30 && daysAgo < 60) 'reportes anterior',
    };

    // (adelanto, hace cuántos días entró, hace cuántos se cerró)
    const cases = [
      (500, 0, 0),
      (500, 3, 0),
      (500, 8, 0),
      (500, 8, 3),
      (500, 31, 0),
      (500, 31, 8),
      (500, 45, 31),
      (500, 70, 31),
      (total, 8, 0),
      (0, 0, 0),
    ];
    for (final (advance, paidAgo, closedAgo) in cases) {
      final name =
          'adelanto $advance hace $paidAgo d, cierre hace $closedAgo d';

      test('entregar: $name', () async {
        final before = await allMoney();
        final id = await orders.saveOrder(draft(advance: advance));
        if (advance > 0) await moveAdvance(id, paidAgo);

        var delta = change(before, await allMoney());
        for (final w in windows) {
          expect(delta[w], (
            pocket: seeing(paidAgo).contains(w) ? advance : 0,
            profit: 0,
          ), reason: 'pendiente · $w');
        }

        await orders.deliverOrder(id);
        final cost = (await commerce.getSaleDetail(
          CustomerOrder.saleGroupIdOf(id),
        ))!.totalCostCup;
        await moveClosing(id, closedAgo);

        delta = change(before, await allMoney());
        for (final w in windows) {
          expect(delta[w], (
            pocket:
                (seeing(paidAgo).contains(w) ? advance : 0) +
                (seeing(closedAgo).contains(w) ? total - advance : 0),
            profit: seeing(closedAgo).contains(w) ? total - cost : 0,
          ), reason: 'entregado · $w');
        }
      });

      if (advance == 0) continue;
      for (final kept in [true, false]) {
        test('cancelar (${kept ? 'se queda' : 'devuelve'}): $name', () async {
          final before = await allMoney();
          final id = await orders.saveOrder(draft(advance: advance));
          await moveAdvance(id, paidAgo);
          await orders.cancelOrder(id, keepAdvance: kept);
          await moveClosing(id, closedAgo);

          final delta = change(before, await allMoney());
          for (final w in windows) {
            expect(delta[w], (
              pocket:
                  (seeing(paidAgo).contains(w) ? advance : 0) -
                  (!kept && seeing(closedAgo).contains(w) ? advance : 0),
              profit: kept && seeing(closedAgo).contains(w) ? advance : 0,
            ), reason: w);
          }
        });
      }
    }

    test('las filas de Ventas suman lo mismo que su total', () async {
      final ids = [
        for (final name in ['Entregada', 'Devuelto', 'Quedado'])
          await orders.saveOrder(draft(name: name, advance: 500)),
      ];
      await orders.deliverOrder(ids[0]);
      await orders.cancelOrder(ids[1], keepAdvance: false);
      await orders.cancelOrder(ids[2], keepAdvance: true);
      final overview = await commerce.getSalesOverview(SalesFeedPeriod.week);
      expect(
        overview.items
            .where((i) => i.kind != SalesActivityKind.loss)
            .fold(0, (s, i) => s + i.amountCup),
        overview.moneyInCup,
      );
      final sale = overview.items.singleWhere(
        (i) => i.id == CustomerOrder.saleGroupIdOf(ids[0]),
      );
      expect((sale.kind, sale.amountCup), (SalesActivityKind.homeSale, 700));
      expect(sale.title, 'Encargo de Entregada');
    });
  });

  group('deshacer', () {
    test(
      'la entrega: vuelven las unidades y el adelanto sigue una vez',
      () async {
        final stock = await homeStock();
        final id = await orders.saveOrder(draft(advance: 500));
        await moveAdvance(id, 8);
        final pending = await allMoney();
        await orders.deliverOrder(id);
        final delivered = await allMoney();

        await orders.reopenOrder(id);
        expect((await orders.getOrder(id))!.isPending, isTrue);
        expect((await orders.getOrder(id))!.closedAt, isNull);
        expect(await homeStock(), stock);
        expect(await allMoney(), pending);

        await orders.deliverOrder(id);
        expect(await allMoney(), delivered);
      },
    );

    test('borrar la venta reabre el encargo', () async {
      final id = await orders.saveOrder(draft(advance: 500));
      final pending = await allMoney();
      await orders.deliverOrder(id);
      final group = CustomerOrder.saleGroupIdOf(id);

      await expectLater(
        commerce.updateSingleProductSale(
          UpdateSaleDraft(
            saleGroupId: group,
            productId: _pol,
            newUnits: 1,
            newTotalAmountCup: 1,
            paymentMethod: PaymentMethod.cash,
          ),
        ),
        throwsStateError,
      );
      final rows = await commerce.deleteSaleGroup(group);
      expect((await orders.getOrder(id))!.isPending, isTrue);
      expect(await allMoney(), pending);
      // Reponer esas filas duplicaría la venta al volver a entregar.
      await expectLater(commerce.restoreSaleRows(rows), throwsStateError);
      expect(await orderSales(id), isEmpty);
    });

    test('una cancelación, con o sin adelanto devuelto', () async {
      final id = await orders.saveOrder(draft(advance: 500));
      final pending = await allMoney();
      for (final kept in [true, false]) {
        await orders.cancelOrder(id, keepAdvance: kept);
        expect(await allMoney(), isNot(pending));
        await orders.reopenOrder(id);
        expect(await allMoney(), pending);
      }
    });
  });

  group('Inicio', () {
    test('avisa de los atrasados, los de hoy y los de mañana', () async {
      final stock = await homeStock();
      final ids = {
        for (final (name, dueIn, units) in [
          ('Ayer', -1, 1),
          ('Mañana', 1, stock + 4),
          ('Lejos', 3, 1),
        ])
          name: await orders.saveOrder(
            draft(name: name, dueIn: dueIn, units: units),
          ),
      };
      Future<List<DashboardAlert>> alerts() async =>
          (await dashboard.loadSnapshot(
            DashboardPeriod.week,
          )).alerts.where((a) => a.kind == DashboardAlertKind.order).toList();
      final found = await alerts();
      expect(found.map((a) => a.targetOrderId), [ids['Ayer'], ids['Mañana']]);
      expect(found.last.actionKind, DashboardAlertAction.openOrder);
      expect(found.first.lead, 'Encargo de Ayer');
      expect(found.last.why, contains('5 polvorones'));

      // Descartar «mañana» no esconde el aviso de otro día.
      await dashboard.dismissAlert(found.last.key);
      expect((await alerts()).length, 1);
      await orders.saveOrder(
        draft(id: ids['Mañana'], name: 'Mañana', dueIn: -2),
      );
      expect((await alerts()).length, 2);
    });

    test(
      'una tanda sin revisar cubre el encargo, pero no se entrega',
      () async {
        // En casa hay 4 panqués y otros 12 esperan la revisión.
        Future<String> panque(int units, {String? id}) => orders.saveOrder(
          draft(
            id: id,
            lines: [
              OrderLine(
                productId: 'prod_panque',
                units: units,
                unitPriceCup: 180,
              ),
            ],
          ),
        );
        Future<String> why() async => (await dashboard.loadSnapshot(
          DashboardPeriod.week,
        )).alerts.firstWhere((a) => a.kind == DashboardAlertKind.order).why;

        final id = await panque(10);
        final line = (await orders.getNeeds()).forOrder(id).single;
        expect(
          (line.atHome, line.missingAtHome, line.inProgress, line.toBake),
          (4, 6, 6, 0),
        );
        expect(await why(), 'Lo que falta está en el horno o por revisar.');
        await expectLater(
          orders.deliverOrder(id),
          throwsA(isA<OrderStockException>()),
        );

        await panque(20, id: id);
        expect(
          await why(),
          'Te falta hornear 4 panqué, sin contar lo que está en el horno o por '
          'revisar.',
        );
      },
    );

    test('sin tandas todavía, el adelanto y el aviso ya se ven', () async {
      await getIt<LocalDatabaseDt>().clearAllData();
      await db.insert('products', {
        'id': 'p',
        'name': 'Panqué',
        'unit_name': 'unidad',
        'shelf_life_days': 3,
        'default_price_cup': 0,
      });
      expect(
        (await dashboard.loadSnapshot(DashboardPeriod.week)).hasAnyActivity,
        isFalse,
      );
      await orders.saveOrder(
        draft(
          advance: 50,
          lines: const [OrderLine(productId: 'p', units: 1, unitPriceCup: 100)],
        ),
      );
      final snap = await dashboard.loadSnapshot(DashboardPeriod.week);
      expect((snap.hasAnyActivity, snap.pocketCup), (true, 50));
      expect(snap.alerts.single.kind, DashboardAlertKind.order);
      final overview = await commerce.getSalesOverview(SalesFeedPeriod.week);
      expect(overview.hasAnySalesOrDeliveries, isTrue);
    });

    test('borrar todo también borra los encargos', () async {
      await orders.saveOrder(draft());
      await getIt<LocalDatabaseDt>().clearAllData();
      expect(await orders.getPendingOrders(), isEmpty);
      expect(await db.query('order_lines'), isEmpty);
    });
  });
}
