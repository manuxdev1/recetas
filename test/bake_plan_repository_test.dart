import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _pol = 'prod_polvorones';

void main() {
  late BakePlanRepository plans;
  late CatalogRepository catalog;
  late BatchRepository batches;
  late OrderRepository orders;
  late LocalDatabaseDt database;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await getIt<OnboardingRepository>().startWithSampleData();
    plans = getIt();
    catalog = getIt();
    batches = getIt();
    orders = getIt();
    database = getIt();
  });

  tearDown(resetDI);

  final now = DateTime.now();
  DateTime day(int offset) =>
      DateTime.utc(now.year, now.month, now.day + offset);

  Future<void> add(String versionId, [double multiplier = 1, DateTime? day]) =>
      plans.addItems([
        BakePlanItemDraft(
          versionId: versionId,
          multiplier: multiplier,
          day: day,
        ),
      ]);

  Future<void> order(int units, {int dueIn = 1}) => orders.saveOrder(
    CustomerOrderDraft(
      customerName: 'María',
      dueDay: day(dueIn),
      lines: [OrderLine(productId: _pol, units: units, unitPriceCup: 100)],
    ),
  );

  Future<NewBatchDraft> draftOf(BakePlanItem item) async =>
      buildBatchDraftFromDetail(
        (await catalog.getVersionDetail(item.versionId))!,
        planItem: item,
      );

  Map<String, double> toBuy(BakePlan plan) => {
    for (final s in plan.shopping.toBuy) s.supplyName: s.suggestedBuyQty,
  };

  test('guarda, ordena por día, cambia y quita', () async {
    var changes = 0;
    final sub = plans.watchChanges.listen((_) => changes++);
    addTearDown(sub.cancel);
    await add('ver_pan_v1');
    await add('ver_panq_v2', 0.5, day(3));
    await add('ver_pol_v3', 2, day(1));

    final items = await plans.getItems();
    expect(
      [for (final i in items) (i.productName, i.units, i.day)],
      [('Polvorones', 200, day(1)), ('Panqué', 6, day(3)), ('Pan', 20, null)],
    );

    await plans.updateItem(
      items.first.id,
      const BakePlanItemDraft(versionId: 'ver_pol_v2', multiplier: 1.5),
    );
    await plans.removeItem(items[1].id);
    expect(
      [for (final i in await plans.getItems()) (i.versionId, i.units, i.day)],
      [('ver_pan_v1', 20, null), ('ver_pol_v2', 143, null)],
    );
    expect(changes, 5);
  });

  test('un tamaño que no se puede hornear no entra, ni lo demás', () async {
    await expectLater(
      plans.addItems(const [
        BakePlanItemDraft(versionId: 'ver_pan_v1'),
        BakePlanItemDraft(versionId: 'ver_pan_v1', multiplier: 3),
      ]),
      throwsArgumentError,
    );
    expect(await plans.getItems(), isEmpty);
  });

  test(
    'lo que falta comprar sale del almacén y cambia con cada compra',
    () async {
      await add('ver_pol_v3', 2);
      await add('ver_panq_v2');
      var plan = await plans.getPlan();
      expect(toBuy(plan), {'Harina': 0.7, 'Manteca': 0.8, 'Huevos': 1});
      expect(plan.shopping.costCup, 385 + 2240 + 90);
      expect(plan.shopping.toReview, isEmpty);

      await catalog.recordSupplyPurchase(
        const SupplyPurchaseDraft(
          supplyId: 'sup_butter',
          quantity: 0.8,
          unit: 'L',
          totalPaidCup: 2400,
        ),
      );
      plan = await plans.getPlan();
      expect(toBuy(plan), {'Harina': 0.7, 'Huevos': 1});
      // La que falta se compra al último precio, y el del insumo no cambió.
      expect(plan.shopping.costCup, 475);
    },
  );

  test('la equivalencia del insumo resuelve la medida desconocida', () async {
    await database.db.update(
      'recipe_ingredients',
      {'unit': 'paquete'},
      where: 'id = ?',
      whereArgs: ['ri_21'],
    );
    await add('ver_pan_v1');
    var plan = await plans.getPlan();
    expect(plan.shopping.toReview.single.recipeAmounts, {'paquete': 0.6});
    expect(plan.shopping.isReady, isFalse);

    await catalog.saveSupply(
      const SupplyDraft(
        id: 'sup_flour',
        name: 'Harina',
        buyUnit: 'lb',
        priceCup: 550,
        conversions: [
          SupplyConversionDraft(recipeUnit: 'paquete', unitsPerBuyUnit: 0.1),
        ],
      ),
    );
    plan = await plans.getPlan();
    expect(plan.shopping.toReview, isEmpty);
    expect(toBuy(plan), {'Harina': 1.5});
  });

  group('encargos', () {
    test('sugiere lo que falta hasta la media tanda siguiente', () async {
      // En casa hay 41.
      await order(121, dueIn: 2);
      final suggestion = (await plans.getPlan()).suggestions.single;
      expect(suggestion.missingUnits, 80);
      expect((suggestion.totalMultiplier, suggestion.units), (1, 100));
      expect(suggestion.dueAt.day, day(2).day);

      await plans.addItems(suggestion.toDrafts());
      final plan = await plans.getPlan();
      expect(plan.suggestions, isEmpty);
      expect(plan.items.single.versionId, 'ver_pol_v3');
    });

    test('con plan a medias pide solo el resto y para el día que toca', () async {
      await order(121, dueIn: 1);
      await order(70, dueIn: 4);
      await add('ver_pol_v3');
      final suggestion = (await plans.getPlan()).suggestions.single;
      // 191 pedidos − 41 en casa − 100 del plan, y el primero ya está cubierto.
      expect(suggestion.missingUnits, 50);
      expect(suggestion.dueAt.day, day(4).day);
      expect(suggestion.batches, [0.5]);
    });

    test('no vuelve a pedirlo mientras la tanda está en el horno', () async {
      await order(121);
      await plans.addItems(
        (await plans.getPlan()).suggestions.single.toDrafts(),
      );
      final item = (await plans.getItems()).single;
      final batch = await batches.startBakingBatch(await draftOf(item));
      var plan = await plans.getPlan();
      expect(plan.items, isEmpty);
      expect(plan.suggestions, isEmpty);

      await batches.completeCurrentStage(batch.id, force: true);
      await batches.completeCurrentStage(batch.id, force: true);
      expect(
        (await batches.getBatchById(batch.id))!.status,
        BatchStatus.pendingQc,
      );
      plan = await plans.getPlan();
      expect(plan.suggestions, isEmpty);
    });

    test(
      'un producto sin receta se avisa aunque no se pueda agregar',
      () async {
        final product = await catalog.saveProduct(
          const ProductDraft(
            name: 'Masareal',
            unitName: 'u',
            shelfLifeDays: 5,
            defaultPriceCup: 50,
          ),
        );
        await orders.saveOrder(
          CustomerOrderDraft(
            customerName: 'Ana',
            dueDay: day(1),
            lines: [
              OrderLine(productId: product.id, units: 5, unitPriceCup: 50),
            ],
          ),
        );
        final suggestion = (await plans.getPlan()).suggestions.single;
        expect(suggestion.versionId, isNull);
        expect(suggestion.toDrafts(), isEmpty);
      },
    );
  });

  group('sale del plan solo si la tanda se guardó', () {
    test('al empezar el horno, a su tamaño y descontando lo suyo', () async {
      await add('ver_pol_v3', 2);
      await add('ver_pol_v3', 2);
      final item = (await plans.getItems()).first;
      final draft = await draftOf(item);
      expect((draft.multiplier, draft.expectedUnits), (2, 200));
      expect((await plans.getItems()).length, 2, reason: 'solo lo miró');

      await batches.startBakingBatch(
        draft.copyWith(multiplier: 1, expectedUnits: 100),
      );
      expect((await plans.getItems()).single.id, isNot(item.id));
    });

    test('al anotar «Ya lo hice»', () async {
      await add('ver_panq_v2');
      final item = (await plans.getItems()).single;
      await batches.recordCompletedBatch(await draftOf(item), goodUnits: 12);
      expect(await plans.getItems(), isEmpty);
    });

    test('si falla al guardar, sigue en el plan', () async {
      await add('ver_panq_v2');
      final item = (await plans.getItems()).single;
      final draft = await draftOf(item);
      await expectLater(
        batches.recordCompletedBatch(draft, goodUnits: 0),
        throwsArgumentError,
      );
      // Falla después de tocar el plan, dentro de la transacción.
      await database.db.execute('DROP TABLE batch_stages');
      await expectLater(batches.startBakingBatch(draft), throwsException);
      await expectLater(
        batches.recordCompletedBatch(draft, goodUnits: 12),
        throwsException,
      );
      expect((await plans.getItems()).single.id, item.id);
    });

    test('una tanda hecha por fuera del plan no lo toca', () async {
      await add('ver_panq_v2');
      final detail = (await catalog.getVersionDetail('ver_panq_v2'))!;
      await batches.startBakingBatch(buildBatchDraftFromDetail(detail));
      expect(await plans.getItems(), hasLength(1));
    });
  });

  test('borrar una versión la quita del plan y deja el resto sano', () async {
    final version = await catalog.cloneVersionWithNote(
      baseVersionId: 'ver_pol_v3',
      changeNote: 'Prueba',
    );
    await add(version.id);
    await add('ver_pan_v1');
    expect(
      await catalog.deleteRecipeVersion(version.id),
      DeleteRecipeVersionResult.deleted,
    );
    final plan = await plans.getPlan();
    expect(plan.items.single.versionId, 'ver_pan_v1');
    expect(plan.shopping.isReady, isTrue);
    expect(await database.db.query('bake_plan_items'), hasLength(1));
  });

  test('borrar los datos también borra el plan', () async {
    await add('ver_pan_v1');
    await database.clearAllData();
    expect(await database.db.query('bake_plan_items'), isEmpty);
    expect(await database.hasBusinessData(), isFalse);
  });

  test('sin plan no hay nada que comprar ni que presumir', () async {
    final plan = await plans.getPlan();
    expect(plan.items, isEmpty);
    expect(plan.suggestions, isEmpty);
    expect(plan.shopping.isReady, isFalse);
  });
}
