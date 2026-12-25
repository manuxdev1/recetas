import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/device/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/device/repositories.dart';
import 'package:recetas/ui/screen/quick_purchase/screens.dart';
import 'package:recetas/ui/screen/supply_detail/screens.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _BrokenSound extends Fake implements NotificationsRepository {
  @override
  Future<void> playSound(BakerySound sound) => throw StateError('sin audio');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  group('Nombre del sitio', () {
    const known = ['La Cuevita', 'José, el de la moto'];
    for (final (typed, expected) in <(String?, String?)>[
      ('la cuevita', 'La Cuevita'),
      ('  LA   CUEVITA ', 'La Cuevita'),
      ('La Cuevíta', 'La Cuevita'),
      ('jose, el de la moto', 'José, el de la moto'),
      ('  Mercado   de 19 ', 'Mercado de 19'),
      ('La Cuevita 2', 'La Cuevita 2'),
      ('   ', null),
      ('', null),
      (null, null),
    ]) {
      test('«$typed» queda en «$expected»', () {
        expect(purchasePlaceName(typed, known), expected);
      });
    }
  });

  group('Dónde te salió mejor', () {
    final now = DateTime(2026, 12, 25, 9);

    SupplyPurchaseRecord bought(
      String? place,
      int unitPrice, {
      int daysAgo = 0,
      double quantity = 2,
      String unit = 'lb',
    }) => SupplyPurchaseRecord(
      id: '$place$daysAgo$unitPrice',
      quantity: quantity,
      unit: unit,
      totalPaidCup: (unitPrice * quantity).round(),
      unitPriceCup: unitPrice,
      purchasedAt: DateTime(2026, 12, 25 - daysAgo, 23),
      place: place,
    );

    PlaceComparison compare(
      List<SupplyPurchaseRecord> purchases, {
      String buyUnit = 'lb',
      Map<String, double> conversions = const {},
    }) => PlaceComparison.of(
      purchases: purchases,
      buyUnit: buyUnit,
      conversions: conversions,
      now: now,
    );

    List<String> names(PlaceComparison c) => [
      for (final price in c.places) price.place,
    ];

    test('último precio de cada sitio, del más barato al más caro', () {
      final result = compare([
        bought('Mercado', 550, daysAgo: 2),
        bought('La Cuevita', 500, daysAgo: 5),
        // Más barato, pero ya no es el último de La Cuevita.
        bought('la cuevíta', 300, daysAgo: 20),
        bought('José', 600, daysAgo: 1),
        bought(null, 100, daysAgo: 1),
      ]);
      expect(names(result), ['La Cuevita', 'Mercado', 'José']);
      expect(result.cheapest?.place, 'La Cuevita');
      expect(result.cheapest?.daysAgo, 5);
      expect(
        [for (final price in result.places) result.savingOf(price)],
        [100, 50, null],
      );
    });

    test('un solo sitio no se compara', () {
      final result = compare([
        bought('La Cuevita', 500),
        bought('LA CUEVITA', 450, daysAgo: 3),
        bought(null, 700),
      ]);
      expect(result.canCompare, isFalse);
      expect(result.cheapest, isNull);
    });

    test('a los 30 días todavía vale y a los 31 ya no', () {
      final limit = compare([
        bought('La Cuevita', 400, daysAgo: 30),
        bought('Mercado', 550),
      ]);
      expect(limit.cheapest?.place, 'La Cuevita');

      final late = compare([
        bought('La Cuevita', 400, daysAgo: 31),
        bought('Mercado', 550),
      ]);
      expect(late.canCompare, isTrue);
      expect(late.cheapest, isNull);
      expect(names(late), ['Mercado', 'La Cuevita']);
      expect(late.places.last.isCurrent, isFalse);
      expect(late.savingOf(late.places.last), isNull);
    });

    test('uno viejo no gana ni cuenta como el más caro', () {
      final result = compare([
        bought('Barato de antes', 100, daysAgo: 60),
        bought('Caro de antes', 900, daysAgo: 45),
        bought('Mercado', 550),
        bought('La Cuevita', 500),
      ]);
      expect(names(result), [
        'La Cuevita',
        'Mercado',
        'Caro de antes',
        'Barato de antes',
      ]);
      expect(result.cheapest?.place, 'La Cuevita');
      expect(result.savingOf(result.places.first), 50);
    });

    test('al mismo precio ninguno es más barato', () {
      final result = compare([
        bought('Mercado', 500),
        bought('La Cuevita', 500, daysAgo: 1),
      ]);
      expect(result.canCompare, isTrue);
      expect(result.cheapest, isNull);
      expect(result.savingOf(result.places.first), isNull);
    });

    test('compara en la unidad de hoy aunque antes comprara por otra', () {
      final result = compare([
        // 1 CUP por g son 1000 por kg: más caro que 900.
        bought('Mercado', 1, quantity: 500, unit: 'g'),
        bought('La Cuevita', 900, unit: 'kg'),
      ], buyUnit: 'kg');
      expect(result.cheapest?.place, 'La Cuevita');
      expect(result.places.last.unitPriceCup, closeTo(1000, 1e-6));
    });

    test('lo que no se sabe pasar a la unidad de hoy queda fuera', () {
      final purchases = [
        bought('Mercado', 5, unit: 'botella'),
        bought('La Cuevita', 900, unit: 'L'),
      ];
      expect(compare(purchases, buyUnit: 'L').canCompare, isFalse);
      final known = compare(
        purchases,
        buyUnit: 'L',
        conversions: const {'botella': 2},
      );
      expect(known.cheapest?.place, 'Mercado');
      expect(known.cheapest?.unitPriceCup, 10);
    });

    test('en gramos no pierde los decimales', () {
      SupplyPurchaseRecord grams(String place, int total) =>
          SupplyPurchaseRecord(
            id: place,
            quantity: 1000,
            unit: 'g',
            totalPaidCup: total,
            unitPriceCup: 1,
            purchasedAt: now,
            place: place,
          );
      final result = compare([
        grams('Mercado', 1400),
        grams('La Cuevita', 1100),
      ], buyUnit: 'g');
      expect(result.cheapest?.place, 'La Cuevita');
      expect(result.savingOf(result.cheapest!), closeTo(0.3, 1e-9));
    });
  });

  group('con la base de verdad', () {
    late CatalogRepository catalog;
    late Supply flour;
    late Supply sugar;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await resetDI();
      await initializeDI(
        dbFactory: databaseFactoryFfi,
        dbPath: inMemoryDatabasePath,
      );
      catalog = getIt();
      Future<Supply> supply(String name) => catalog.saveSupply(
        SupplyDraft(name: name, buyUnit: 'lb', priceCup: 500, conversions: []),
      );
      flour = await supply('Harina');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      sugar = await supply('Azúcar');
    });

    tearDown(resetDI);

    Future<RecordedSupplyPurchase> buy(
      Supply supply,
      int total, {
      String? place,
      double quantity = 2,
    }) async {
      // El id de la compra lleva el milisegundo.
      await Future<void>.delayed(const Duration(milliseconds: 2));
      return catalog.recordSupplyPurchase(
        SupplyPurchaseDraft(
          supplyId: supply.id,
          quantity: quantity,
          unit: supply.buyUnit,
          totalPaidCup: total,
          place: place,
        ),
      );
    }

    Future<List<SupplyPurchaseRecord>> purchases(Supply supply) async =>
        (await catalog.getSupplyDetail(supply.id))!.purchases;

    test('guarda el sitio como lo escribió la primera vez', () async {
      await buy(flour, 1000, place: '  La   Cuevita ');
      await buy(sugar, 900, place: 'Mercado');
      await buy(sugar, 900, place: 'la cuevíta');
      await buy(flour, 900, place: '  ');
      expect(
        [for (final record in await purchases(flour)) record.place],
        [null, 'La Cuevita'],
      );
      expect((await purchases(sugar)).first.place, 'La Cuevita');
      // Primero el último sitio donde compró.
      expect(await catalog.getPurchasePlaces(), ['La Cuevita', 'Mercado']);
    });

    test('dice el más barato solo de lo que se puede comparar', () async {
      await buy(flour, 1100, place: 'Mercado');
      await buy(sugar, 800, place: 'Mercado');
      expect(await catalog.getCheapestPlaces(), isEmpty);
      await buy(flour, 1000, place: 'La Cuevita');
      final cheapest = await catalog.getCheapestPlaces();
      expect(cheapest.keys, [flour.id]);
      expect(cheapest[flour.id]!.place, 'La Cuevita');
      expect(cheapest[flour.id]!.unitPriceCup, 500);
    });

    test('deshacer borra también el sitio', () async {
      final recorded = await buy(flour, 1000, place: 'La Cuevita');
      await catalog.undoSupplyPurchase(recorded);
      expect(await purchases(flour), isEmpty);
      expect(await catalog.getPurchasePlaces(), isEmpty);
      final supply = (await catalog.getSupplyDetail(flour.id))!.supply;
      expect(supply.stockQuantity, 0);
      expect(supply.lastPriceCup, 500);
    });

    test('S51 compara con las compras del insumo', () async {
      await buy(flour, 1100, place: 'Mercado');
      await buy(flour, 1000, place: 'La Cuevita');
      final viewModel = getIt<SupplyDetailViewModel>();
      await viewModel.init(flour.id);
      expect(viewModel.placeComparison!.cheapest?.place, 'La Cuevita');
      viewModel.dispose();
    });

    Future<QuickPurchaseViewModel> open({
      String? supplyId,
      List<String>? queue,
    }) async {
      final viewModel = getIt<QuickPurchaseViewModel>();
      addTearDown(viewModel.dispose);
      await viewModel.init(initialSupplyId: supplyId, queuedSupplyIds: queue);
      return viewModel;
    }

    group('Compré (S53)', () {
      test('dos toques seguidos guardan una sola compra', () async {
        final viewModel = await open(supplyId: flour.id);
        final results = await Future.wait([
          viewModel.savePurchase(),
          viewModel.savePurchase(),
        ]);
        expect(results.nonNulls, hasLength(1));
        expect(await viewModel.savePurchase(), isNull);
        expect(await purchases(flour), hasLength(1));
        expect(viewModel.isSaved, isTrue);
        expect(viewModel.canSave, isFalse);
        // Ya entró: no se suma otra vez.
        expect(viewModel.previewNewStock, viewModel.quantity);
      });

      test('cambiar algo deja anotar otra; confirmar lo mismo no', () async {
        final viewModel = await open(supplyId: flour.id);
        await viewModel.setTotalPaidCup(700);
        await viewModel.savePurchase();

        await viewModel.setTotalPaidCup(700);
        await viewModel.setQuantity(viewModel.quantity);
        expect(viewModel.totalPaidCup, 700);
        await viewModel.selectSupply(flour.id);
        expect(viewModel.isSaved, isTrue);

        await viewModel.setTotalPaidCup(800);
        expect(viewModel.canSave, isTrue);
        await viewModel.savePurchase();
        await viewModel.setQuantity(3);
        expect(viewModel.canSave, isTrue);
        await viewModel.savePurchase();
        await viewModel.selectSupply(sugar.id);
        expect(viewModel.canSave, isTrue);
        expect(await purchases(flour), hasLength(3));
      });

      test('confirmar la cantidad que se ve no toca el total', () async {
        final viewModel = getIt<QuickPurchaseViewModel>();
        addTearDown(viewModel.dispose);
        await viewModel.init(
          initialSupplyId: flour.id,
          initialQuantity: 4.4092,
          initialTotalCup: 2000,
        );
        for (final saved in [false, true]) {
          await viewModel.setQuantity(4.41);
          expect(viewModel.quantity, 4.4092);
          expect(viewModel.totalPaidCup, 2000);
          expect(viewModel.isSaved, saved);
          await viewModel.savePurchase();
        }
        expect((await purchases(flour)).single.totalPaidCup, 2000);
      });

      test('si falla algo después de guardar, no dice que falló', () async {
        final viewModel = QuickPurchaseViewModel(catalog, _BrokenSound());
        addTearDown(viewModel.dispose);
        await viewModel.init(initialSupplyId: flour.id);
        expect(await viewModel.savePurchase(), isNotNull);
        expect(viewModel.isSaved, isTrue);
        expect(await viewModel.savePurchase(), isNull);
        expect(await purchases(flour), hasLength(1));
      });

      test('si no se guarda, se puede intentar otra vez', () async {
        final viewModel = await open(supplyId: flour.id);
        final db = getIt<LocalDatabaseDt>().db;
        await db.execute(
          'CREATE TRIGGER t BEFORE INSERT ON supply_purchases '
          "BEGIN SELECT RAISE(ABORT, 'no'); END",
        );
        await expectLater(viewModel.savePurchase(), throwsA(anything));
        expect(viewModel.isSaved, isFalse);
        expect(viewModel.canSave, isTrue);
        await db.execute('DROP TRIGGER t');
        expect(await viewModel.savePurchase(), isNotNull);
        expect(await purchases(flour), hasLength(1));
      });

      test('si no se puede deshacer, sigue guardada', () async {
        final viewModel = await open(supplyId: flour.id);
        await viewModel.savePurchase();
        final db = getIt<LocalDatabaseDt>().db;
        await db.execute(
          'CREATE TRIGGER t BEFORE DELETE ON supply_purchases '
          "BEGIN SELECT RAISE(ABORT, 'no'); END",
        );
        await expectLater(viewModel.undoLastPurchase(), throwsA(anything));
        expect(viewModel.isSaved, isTrue);
        expect(viewModel.canSave, isFalse);
        await db.execute('DROP TRIGGER t');
        await viewModel.undoLastPurchase();
        expect(await purchases(flour), isEmpty);
      });

      test('deshacer deja guardar de nuevo con lo mismo', () async {
        final viewModel = await open(supplyId: flour.id);
        await viewModel.setTotalPaidCup(700);
        viewModel.setPlace('La Cuevita');
        await viewModel.savePurchase();
        await viewModel.undoLastPurchase();
        expect(await purchases(flour), isEmpty);
        expect(viewModel.canSave, isTrue);
        expect(viewModel.totalPaidCup, 700);
        expect(viewModel.place, 'La Cuevita');
        expect(viewModel.recentPlaces, isEmpty);
        await viewModel.savePurchase();
        expect((await purchases(flour)).single.place, 'La Cuevita');
      });

      test('no guarda mientras se llenan los datos del otro insumo', () async {
        final viewModel = await open(supplyId: flour.id);
        await viewModel.setTotalPaidCup(7777);
        final selecting = viewModel.selectSupply(sugar.id);
        expect(await viewModel.savePurchase(), isNull);
        await selecting;
        expect(await purchases(sugar), isEmpty);
        expect(viewModel.totalPaidCup, isNot(7777));
        expect(viewModel.canSave, isTrue);
      });

      test('en serie, un toque doble no anota el siguiente', () async {
        final viewModel = await open(queue: [flour.id, sugar.id]);
        viewModel.setPlace('la cuevita');
        final first = viewModel.savePurchase();
        final second = viewModel.savePurchase();
        expect((await first)?.movedNext, isTrue);
        expect(await second, isNull);
        // El segundo toque puede caer cuando ya se ve la compra siguiente.
        expect(await viewModel.savePurchase(), isNull);
        expect(await purchases(sugar), isEmpty);
        expect(viewModel.selectedSupplyId, sugar.id);
        // El sitio sigue puesto.
        expect(viewModel.place, 'la cuevita');

        await Future<void>.delayed(QuickPurchaseViewModel.doubleTapWindow);
        expect((await viewModel.savePurchase())?.movedNext, isFalse);
        expect((await purchases(sugar)).single.place, 'la cuevita');
        expect(await purchases(flour), hasLength(1));
        expect(viewModel.isSaved, isTrue);
        expect(viewModel.savedPlace, 'la cuevita');
        await viewModel.selectSupply(flour.id);
        viewModel.setPlace('LA CUEVÍTA');
        expect(viewModel.savedPlace, 'la cuevita');
      });

      test('una cantidad que llega hecha no se redondea', () async {
        final viewModel = getIt<QuickPurchaseViewModel>();
        addTearDown(viewModel.dispose);
        await viewModel.init(
          initialSupplyId: sugar.id,
          initialQuantity: 0.355,
          initialTotalCup: 710,
        );
        expect(viewModel.selectedSupplyId, sugar.id);
        expect(viewModel.quantity, 0.355);
        expect(viewModel.totalPaidCup, 710);
        expect(viewModel.canSave, isTrue);
      });
    });
  });

  test('de la versión 10 a la 11 no se pierde ni se inventa nada', () async {
    final root = await Directory.systemTemp.createTemp('recetas_v11_test');
    addTearDown(() => root.delete(recursive: true));
    final db = LocalDatabaseImplDt(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, 'recetas.db'),
    );
    await db.init();
    addTearDown(db.close);
    await SampleDataSeeder.seed(db);
    await db.db.execute(
      'ALTER TABLE supply_purchases DROP COLUMN purchase_place',
    );
    await db.db.setVersion(10);
    final before = await db.db.query('supply_purchases');
    expect(before.first, isNot(contains('purchase_place')));
    await db.close();

    await db.init();
    expect(await db.db.getVersion(), 11);
    expect(await db.db.query('supply_purchases'), [
      for (final row in before) {...row, 'purchase_place': null},
    ]);
  });
}
