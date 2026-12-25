import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/datasource/settings/datasources.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/data/model/settings/models.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/dashboard/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/dashboard/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Batch;

const String _v3 = 'ver_pol_v3';
const String _t12 = 'batch_pol_12';

/// Archivo real, sin la hoja del sistema ni el selector.
class _TestRecipeFileDt extends RecipeFileImplDt {
  _TestRecipeFileDt({super.tempDir});

  String? path;

  @override
  Future<bool> shareFile(String path, {Rectangle<double>? origin}) async {
    this.path = path;
    return true;
  }

  @override
  Future<String?> pickFile() async => path;
}

void main() {
  late CatalogRepository catalog;
  late BatchRepository batches;
  late DashboardRepository dashboard;
  late SettingsRepository settings;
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
    catalog = getIt();
    batches = getIt();
    dashboard = getIt();
    settings = getIt();
    database = getIt();
  });

  tearDown(resetDI);

  group('la cuenta', () {
    for (final (minutes, profit, perHour) in [
      (180, 1200, 400),
      (90, 1000, 667),
      (45, 0, 0),
      (120, -500, -250),
      (null, 1200, null),
      (0, 1200, null),
      (-5, 1200, null),
      (60, null, null),
    ]) {
      test('$profit CUP en $minutes min → $perHour la hora', () {
        expect(
          WorkTimeMath.perHourCup(profitCup: profit, minutes: minutes),
          perHour,
        );
      });
    }

    test('el precio mínimo paga la hora justo o de más, nunca de menos', () {
      for (final cost in [0, 688, 2064, 3820]) {
        for (final minutes in [5, 50, 180]) {
          for (final hour in [1, 299, 500]) {
            for (final units in [1, 12, 95]) {
              final price = WorkTimeMath.minUnitPriceCup(
                batchCostCup: cost,
                minutes: minutes,
                hourlyValueCup: hour,
                units: units,
              );
              expect(price % 5, 0);
              final perHour = WorkTimeMath.perHourCup(
                profitCup: price * units - cost,
                minutes: minutes,
              )!;
              expect(perHour, greaterThanOrEqualTo(hour));
            }
          }
        }
      }
      // (3820 + 1500) / 100 = 53,2.
      expect(
        WorkTimeMath.minUnitPriceCup(
          batchCostCup: 3820,
          minutes: 180,
          hourlyValueCup: 500,
          units: 100,
        ),
        55,
      );
    });
  });

  group('versión', () {
    test('lo que deja la tanda completa, o nada si falta un dato', () async {
      Future<int?> profit() async =>
          (await catalog.getVersionFullStats(_v3))!.expectedBatchProfitCup;
      // 100 × 100 − (3.610 de insumos + 210 de gastos).
      expect(await profit(), 6180);

      await database.db.update(
        'recipe_ingredients',
        {'unit': 'g'},
        where: 'id = ?',
        whereArgs: ['ri_2'],
      );
      final unsure = (await catalog.getVersionFullStats(_v3))!;
      expect(unsure.expectedBatchProfitCup, isNull);
      expect(unsure.uncostedNames, ['Manteca']);
      await database.db.update(
        'recipe_ingredients',
        {'unit': 'L'},
        where: 'id = ?',
        whereArgs: ['ri_2'],
      );

      await database.db.update(
        'supplies',
        {'last_price_cup': 0},
        where: 'id = ?',
        whereArgs: ['sup_eggs'],
      );
      expect(await profit(), isNull);
      await database.db.update(
        'supplies',
        {'last_price_cup': 90},
        where: 'id = ?',
        whereArgs: ['sup_eggs'],
      );

      await catalog.updateProductDefaultPrice(
        productId: 'prod_polvorones',
        priceCup: 0,
      );
      expect(await profit(), isNull);
    });

    test('anotar el tiempo no crea otra versión y 0 lo borra', () async {
      final before = await database.db.query('recipe_versions');
      await catalog.updateVersionWorkMinutes(versionId: _v3, minutes: 180);
      expect(
        (await catalog.getVersionFullStats(_v3))!.summary.workMinutes,
        180,
      );
      expect(await database.db.query('recipe_versions'), [
        for (final row in before)
          {...row, if (row['id'] == _v3) 'work_minutes': 180},
      ]);
      await catalog.updateVersionWorkMinutes(versionId: _v3, minutes: 0);
      expect(await database.db.query('recipe_versions'), before);
    });

    test('se guarda con el editor y al clonar', () async {
      Future<RecipeVersionSummary> save(String? base, int? minutes) =>
          catalog.saveRecipeVersion(
            RecipeVersionDraft(
              baseVersionId: base,
              productId: 'prod_pan',
              title: 'x',
              expectedYield: 10,
              ingredients: const [
                DraftVersionIngredient(
                  supplyId: 'sup_flour',
                  quantity: 1,
                  unit: 'lb',
                ),
              ],
              stages: const [],
              workMinutes: minutes,
            ),
          );
      final saved = await save(null, 45);
      expect(saved.workMinutes, 45);
      expect((await save(saved.id, 50)).workMinutes, 50);
      final clone = await catalog.cloneVersionWithNote(
        baseVersionId: saved.id,
        changeNote: 'otra',
      );
      expect(clone.workMinutes, 50);
      expect((await save(saved.id, null)).workMinutes, isNull);
    });
  });

  group('tanda', () {
    Future<Batch> bake({bool alreadyDone = false}) async {
      final draft = buildBatchDraftFromDetail(
        (await catalog.getVersionDetail(_v3))!,
        multiplier: 2,
      );
      return alreadyDone
          ? batches.recordCompletedBatch(draft, goodUnits: 200)
          : batches.startBakingBatch(draft);
    }

    test('guarda su tiempo aunque la receta cambie después', () async {
      expect((await bake()).workMinutes, isNull);
      await catalog.updateVersionWorkMinutes(versionId: _v3, minutes: 180);
      final baking = await bake();
      final done = await bake(alreadyDone: true);
      // Una doble no lleva el doble de trabajo: queda lo anotado.
      expect((baking.workMinutes, done.workMinutes), (180, 180));

      await catalog.updateVersionWorkMinutes(versionId: _v3, minutes: 60);
      await batches.updateBatchWorkMinutes(batchId: done.id, minutes: 240);
      expect((await batches.getBatchById(baking.id))!.workMinutes, 180);
      expect((await batches.getBatchById(done.id))!.workMinutes, 240);
      // La que no tenía sigue sin tiempo; la receta solo da el punto de partida.
      final old = (await batches.getBatchDetail(_t12))!;
      expect(old.batch.workMinutes, isNull);
      expect(old.suggestedWorkMinutes, 60);
      await batches.updateBatchWorkMinutes(batchId: done.id, minutes: 0);
      expect((await batches.getBatchById(done.id))!.workMinutes, isNull);
    });

    test('con ventas a medias usa la ganancia hasta ahora', () async {
      await batches.updateBatchWorkMinutes(batchId: _t12, minutes: 180);
      final batch = (await batches.getBatchById(_t12))!;
      // 5.900 que entraron − 55 de 96 del costo (2.097).
      expect(batch.realizedProfitCup, 3803);
      expect(batch.realizedPerHourCup, 1268);
      expect(batch.unsoldUnits, 41);
    });

    test('sin ventas ni pérdidas no hay cifra', () async {
      await batches.updateBatchWorkMinutes(
        batchId: 'batch_panq_6',
        minutes: 60,
      );
      expect(
        (await batches.getBatchById('batch_panq_6'))!.realizedPerHourCup,
        isNull,
      );
      await getIt<CommerceRepository>().recordLoss(
        const LossDraft(
          productId: 'prod_panque',
          units: 2,
          reason: LossReason.stale,
        ),
      );
      // 2 de 12 perdidas de una tanda de 2.064.
      expect(
        (await batches.getBatchById('batch_panq_6'))!.realizedPerHourCup,
        -344,
      );
    });
  });

  group('reportes', () {
    test('solo cuenta tandas del período con tiempo y movimiento', () async {
      Future<WorkTimeSummary> summary(ReportPeriod period) async =>
          (await dashboard.loadReports(period)).workTime;
      final none = await summary(ReportPeriod.week);
      expect((none.batchesCounted, none.batchesMade), (0, 3));
      expect(none.perHourCup, isNull);

      for (final (id, minutes) in [
        (_t12, 180),
        ('batch_pan_9', 60),
        // Sin ventas todavía: no cuenta.
        ('batch_panq_6', 60),
        // De hace 12 días: solo en el mes.
        ('batch_pol_11', 120),
      ]) {
        await batches.updateBatchWorkMinutes(batchId: id, minutes: minutes);
      }
      final week = await summary(ReportPeriod.week);
      // 3.803 de polvorones + 464 de pan, en 4 horas.
      expect((week.batchesCounted, week.batchesMade), (2, 3));
      expect((week.profitCup, week.minutes), (4267, 240));
      expect(week.perHourCup, 1067);

      final month = await summary(ReportPeriod.month);
      expect((month.batchesCounted, month.batchesMade), (3, 5));
      expect(month.minutes, 360);
      final previous = await summary(ReportPeriod.previousMonth);
      expect((previous.batchesCounted, previous.batchesMade), (0, 0));
    });

    test('una tanda con un insumo sin precio no cuenta', () async {
      await batches.updateBatchWorkMinutes(batchId: _t12, minutes: 180);
      await database.db.insert('batch_ingredients', {
        'id': 'x',
        'batch_id': _t12,
        'supply_name': 'Canela',
        'quantity': 1.0,
        'unit': 'g',
        'frozen_unit_price_cup': 0,
        'line_cost_cup': 0,
      });
      final week = (await dashboard.loadReports(ReportPeriod.week)).workTime;
      expect(week.batchesCounted, 0);
      expect((await batches.getBatchDetail(_t12))!.uncostedNames, ['Canela']);

      // Poner el precio en «¿Pasó algo?» lo arregla, aunque el congelado siga
      // en 0.
      await database.db.update('batch_ingredients', {
        'supply_id': 'sup_vanilla',
      });
      await batches.saveBatchEvents(
        batchId: _t12,
        events: const [
          BatchEventDraft(
            kind: BatchEventKind.priceOverride,
            supplyId: 'sup_vanilla',
            supplyName: 'Canela',
            deltaValue: 50,
            baseValue: 0,
            costDeltaCup: 50,
            unitsDelta: 0,
          ),
        ],
      );
      expect((await batches.getBatchDetail(_t12))!.uncostedNames, isEmpty);
      final fixed = (await dashboard.loadReports(ReportPeriod.week)).workTime;
      expect(fixed.batchesCounted, 1);
    });
  });

  test(
    'con el tiempo puesto, todas las cuentas de siempre son iguales',
    () async {
      String row(ReportBreakdownRow r) =>
          '${r.title}|${r.subtitle}|${r.profitCup}|${r.ratio}|${r.isLossSummary}';
      Future<List<Object?>> accounts() async => [
        for (final period in DashboardPeriod.values)
          if (await dashboard.loadSnapshot(period) case final s)
            [
              s.realProfitCup,
              s.pocketCup,
              s.pocketTone,
              s.unitsOnStreet,
              s.amountOwedCup,
              s.batchesInPeriod,
              s.unitsSoldInPeriod,
              for (final a in s.alerts) '${a.key}|${a.lead}|${a.body}|${a.why}',
            ],
        for (final period in ReportPeriod.values)
          if (await dashboard.loadReports(period) case final r)
            [
              r.realProfitCup,
              r.pocketCup,
              r.pocketTone,
              ...r.byProduct.map(row),
              ...r.byBatch.map(row),
              ...r.byPlace.map(row),
            ],
        for (final b in await batches.getAllBatches())
          [
            b.id,
            b.ingredientsCostCup,
            b.extrasCostCup,
            b.totalCostCup,
            b.unitCostCup,
            b.realizedProfitCup,
            b.revenueCup,
          ],
        for (final o in await catalog.getAllVersionPricingOptions())
          [o.versionId, o.todayUnitCostCup, o.todayBatchCostCup],
        for (final i in await catalog.getRecipeBook()) i.todayUnitCostCup,
        for (final table in [
          'sales',
          'settlements',
          'losses',
          'supply_movements',
        ])
          await database.db.query(table),
      ];

      final before = await accounts();
      await settings.setHourlyValueCup(500);
      for (final option in await catalog.getAllVersionPricingOptions()) {
        await catalog.updateVersionWorkMinutes(
          versionId: option.versionId,
          minutes: 180,
        );
      }
      for (final batch in await batches.getAllBatches()) {
        await batches.updateBatchWorkMinutes(batchId: batch.id, minutes: 180);
      }
      expect(await accounts(), before);

      // Rehacer el costo tampoco lo suma.
      final fresh = await batches.recordCompletedBatch(
        buildBatchDraftFromDetail((await catalog.getVersionDetail(_v3))!),
        goodUnits: 100,
      );
      final again = await batches.recalculateBatchCost(fresh.id);
      expect(again!.batch.totalCostCup, fresh.totalCostCup);
      expect(again.batch.ingredientsCostCup, 3610);
      expect(again.batch.workMinutes, 180);
    },
  );

  test('el valor de la hora se guarda, se lee y se apaga', () async {
    final prefs = getIt<LocalPreferencesDt>();
    expect(settings.current.hourlyValueCup, isNull);
    await settings.setHourlyValueCup(500);
    expect(prefs.getInt(SettingsDt.hourlyValueKey), 500);
    await settings.init();
    expect(settings.current.hourlyValueCup, 500);
    // Cambiar otro ajuste no lo pierde.
    await settings.setHapticsEnabled(false);
    expect(settings.current.hourlyValueCup, 500);
    await settings.setHourlyValueCup(0);
    expect(settings.current.hourlyValueCup, isNull);
    expect(prefs.getInt(SettingsDt.hourlyValueKey), isNull);
    expect(
      const SettingsDto(hourlyValueCup: -3).toDomain().hourlyValueCup,
      isNull,
    );
  });

  test('los minutos viajan en la receta compartida; la hora, nunca', () async {
    final root = await Directory.systemTemp.createTemp('recetas_time_test');
    addTearDown(() => root.delete(recursive: true));
    await settings.setHourlyValueCup(77777);
    await catalog.updateVersionWorkMinutes(versionId: _v3, minutes: 180);
    final dt = getIt<CatalogDt>();
    final json = RecipeFileDto.fromVersion(
      (await dt.fetchVersionFullStats(_v3))!,
    ).toJson();
    expect(json['workMinutes'], 180);
    expect(json['formatVersion'], 1);
    expect('$json', isNot(contains('77777')));

    final files = _TestRecipeFileDt(tempDir: () async => root);
    final share = RecipeShareRepositoryImpl(files, dt);
    await share.shareRecipe(_v3);
    expect((await share.openRecipe())!.workMinutes, 180);

    expect(
      RecipeFileDto.fromJson({...json}..remove('workMinutes')).workMinutes,
      isNull,
    );
    for (final bad in [0, -1, 1441]) {
      expect(
        () => RecipeFileDto.fromJson({...json, 'workMinutes': bad}),
        throwsFormatException,
      );
    }
  });

  test('de la versión 9 a la 10 no se pierde ni se inventa nada', () async {
    final root = await Directory.systemTemp.createTemp('recetas_v10_test');
    addTearDown(() => root.delete(recursive: true));
    final db = LocalDatabaseImplDt(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, 'recetas.db'),
    );
    await db.init();
    addTearDown(db.close);
    await SampleDataSeeder.seed(db);
    const tables = ['recipe_versions', 'batches'];
    for (final table in tables) {
      await db.db.execute('ALTER TABLE $table DROP COLUMN work_minutes');
    }
    await db.db.setVersion(9);
    final before = {for (final t in tables) t: await db.db.query(t)};
    expect(before['batches']!.first, isNot(contains('work_minutes')));
    await db.close();

    await db.init();
    expect(await db.db.getVersion(), 10);
    for (final table in tables) {
      expect(await db.db.query(table), [
        for (final row in before[table]!) {...row, 'work_minutes': null},
      ]);
    }
  });
}
