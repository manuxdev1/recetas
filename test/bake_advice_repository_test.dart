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
const String _pan = 'prod_pan';
const String _panque = 'prod_panque';

void main() {
  late BakePlanRepository plans;
  late CatalogRepository catalog;
  late BatchRepository batches;
  late OrderRepository orders;
  late CommerceRepository commerce;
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
    commerce = getIt();
    database = getIt();
  });

  tearDown(resetDI);

  final now = DateTime.now();

  Future<String> order(String productId, int units, {int dueIn = 1}) =>
      orders.saveOrder(
        CustomerOrderDraft(
          customerName: 'María',
          dueDay: DateTime.utc(now.year, now.month, now.day + dueIn),
          lines: [
            OrderLine(productId: productId, units: units, unitPriceCup: 100),
          ],
        ),
      );

  Future<NewBatchDraft> draftOf(String versionId) async =>
      buildBatchDraftFromDetail((await catalog.getVersionDetail(versionId))!);

  test(
    'datos de ejemplo: hacer pan y todavía no lo que sigue sin vender',
    () async {
      final advice = await plans.getAdvice();

      final pan = advice.suggestions.single;
      expect((pan.productId, pan.version?.versionId), (_pan, 'ver_pan_v1'));
      expect((pan.batches.single, pan.units), (1, 20));
      final reason = pan.reasons.single as SoldOutReason;
      // Los 4 de Ana son de hace 3 días, lo que dura.
      expect((reason.soldUnits, reason.days, reason.expiredUnits), (16, 3, 4));
      expect((pan.isReady, pan.bakeNow), (true, 1));
      // 20 × 60 − (608 de insumos + 80 de gas y bolsas).
      expect(pan.profitCup, 512);

      expect(
        [
          for (final hold in advice.holds.cast<OldStockHold>())
            (hold.productId, hold.units, hold.ageDays),
        ],
        [(_pol, 20, 11), (_panque, 12, 4)],
      );
      expect(advice.gap, isNull);
    },
  );

  test('un encargo va primero y dice qué falta comprar', () async {
    await order(_pol, 121);
    final advice = await plans.getAdvice();
    expect(advice.suggestions.map((s) => s.productId), [_pol, _pan]);
    final item = advice.suggestions.first;
    expect((item.reasons.single as OrdersReason).units, 80);
    expect((item.batches.single, item.isReady, item.bakeNow), (1, false, 0.5));
    expect(item.shopping.toBuy.single.supplyName, 'Manteca');
    expect(advice.holds.map((h) => h.productId), [_panque]);
  });

  test('no repite lo del plan ni lo que está en el horno', () async {
    await order(_pol, 121);
    for (final item in (await plans.getAdvice()).suggestions) {
      await plans.addItems(item.toDrafts());
    }
    expect((await plans.getAdvice()).suggestions, isEmpty);

    for (final item in await plans.getItems()) {
      await batches.startBakingBatch(
        buildBatchDraftFromDetail(
          (await catalog.getVersionDetail(item.versionId))!,
          planItem: item,
        ),
      );
    }
    expect(await plans.getItems(), isEmpty);
    expect((await plans.getAdvice()).suggestions, isEmpty);
  });

  test('entregar un encargo no infla lo que se vende', () async {
    await batches.recordCompletedBatch(
      await draftOf('ver_pan_v1'),
      goodUnits: 200,
    );
    await orders.deliverOrder(await order(_pan, 200, dueIn: 0));
    final pan = (await plans.getAdvice()).suggestions.single;
    expect((pan.reasons.single as SoldOutReason).soldUnits, 16);
  });

  test('cuenta lo cuadrado en los lugares y lo que les queda', () async {
    await batches.recordCompletedBatch(
      await draftOf('ver_pan_v1'),
      goodUnits: 20,
    );
    await commerce.recordDelivery(
      sellingPointId: 'sp_marta',
      lines: const [
        DeliveryLineDraft(productId: _pan, units: 20, unitPriceCup: 60),
      ],
    );
    expect((await plans.getAdvice()).suggestions, isEmpty);

    await commerce.closeSettlement(
      const CloseSettlementDraft(
        sellingPointId: 'sp_marta',
        lines: [
          ProductSettlementInput(productId: _pan, unitsSold: 17, unitsLost: 1),
        ],
        receivedAmountCup: 1020,
      ),
    );
    final pan = (await plans.getAdvice()).suggestions.single;
    final reason = pan.reasons.single as RunningOutReason;
    expect((reason.soldUnits, reason.unitsLeft), (33, 2));
  });

  test('anotar la pérdida quita lo viejo', () async {
    await commerce.closeSettlement(
      const CloseSettlementDraft(
        sellingPointId: 'sp_marta',
        lines: [
          ProductSettlementInput(
            productId: _panque,
            unitsSold: 0,
            unitsLost: 8,
          ),
        ],
        receivedAmountCup: 0,
      ),
    );
    await commerce.recordLoss(
      const LossDraft(productId: _panque, units: 4, reason: LossReason.stale),
    );
    final advice = await plans.getAdvice();
    expect(advice.holds.map((h) => h.productId), [_pol]);
  });

  test('también la pérdida anotada directo en el lugar', () async {
    for (final (place, units) in [('sp_marta', 8), (null, 4)]) {
      await commerce.recordLoss(
        LossDraft(
          sellingPointId: place,
          productId: _panque,
          units: units,
          reason: LossReason.stale,
        ),
      );
    }
    final advice = await plans.getAdvice();
    expect(advice.holds.map((h) => h.productId), [_pol]);
  });

  test('sin nada anotado dice qué falta', () async {
    await database.clearAllData();
    expect((await plans.getAdvice()).gap, BakeAdviceGap.recipes);

    await catalog.saveProduct(
      const ProductDraft(
        name: 'Flan',
        unitName: 'u',
        shelfLifeDays: 3,
        defaultPriceCup: 0,
      ),
    );
    expect((await plans.getAdvice()).gap, BakeAdviceGap.recipes);
  });
}
