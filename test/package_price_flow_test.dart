import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/offer_compare/screens.dart';
import 'package:recetas/ui/screen/quick_purchase/screens.dart';
import 'package:recetas/ui/screen/supplies/screens.dart';
import 'package:recetas/ui/screen/supply_editor/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _oil = PackageOffer(content: 800, unit: 'ml', totalCup: 900);

Widget _app(Widget home, {bool dark = false}) => MaterialApp(
  locale: const Locale('es'),
  theme: dark ? AppTheme.dark() : AppTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
  });

  tearDown(resetDI);

  /// Toca [finder] y escribe [keys] en el teclado propio de la app.
  Future<void> enter(
    WidgetTester tester,
    Finder finder,
    List<String> keys,
  ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    final keypad = find.byType(NumericKeypad);
    for (final key in keys) {
      await tester.tap(find.descendant(of: keypad, matching: find.text(key)));
      await tester.pump();
    }
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
  }

  group('Compré (S53)', () {
    test('insumo nuevo por envase anota 0,8 L y el total real', () async {
      final catalog = getIt<CatalogRepository>();
      final viewModel = getIt<QuickPurchaseViewModel>();
      await viewModel.load();
      await viewModel.addNewSupply(
        name: 'Aceite',
        buyUnit: _oil.storageUnit,
        initialPriceCup: _oil.roundedPricePer(_oil.storageUnit)!,
        package: _oil,
      );
      expect(viewModel.quantity, closeTo(0.8, 1e-9));
      expect(viewModel.totalPaidCup, 900);

      await viewModel.savePurchase();

      final supply = (await catalog.getAllSupplies()).single;
      expect(supply.buyUnit, 'L');
      expect(supply.lastPriceCup, 1125);
      expect(supply.stockQuantity, closeTo(0.8, 1e-9));
      final detail = await catalog.getSupplyDetail(supply.id);
      expect(detail!.purchases.single.totalPaidCup, 900);
      viewModel.dispose();
    });

    test('no redondea la cantidad a dos decimales', () async {
      final catalog = getIt<CatalogRepository>();
      final supply = await catalog.createSupply(
        name: 'Vainilla',
        buyUnit: 'L',
        initialPriceCup: 1000,
      );
      final viewModel = getIt<QuickPurchaseViewModel>();
      await viewModel.load(initialSupplyId: supply.id);
      await viewModel.applyPackage(
        const PackageOffer(content: 355, unit: 'ml', totalCup: 710),
      );
      expect(viewModel.quantity, closeTo(0.355, 1e-9));
      expect(viewModel.unitPriceCup, 2000);
      viewModel.dispose();
    });

    test('botella solo admite envases si tiene equivalencia propia', () async {
      final catalog = getIt<CatalogRepository>();
      final plain = await catalog.saveSupply(
        const SupplyDraft(
          name: 'Ron',
          buyUnit: 'botella',
          priceCup: 600,
          conversions: [],
        ),
      );
      final viewModel = getIt<QuickPurchaseViewModel>();
      await viewModel.load(initialSupplyId: plain.id);
      expect(viewModel.canUsePackage, isFalse);

      await catalog.saveSupply(
        SupplyDraft(
          id: plain.id,
          name: 'Ron',
          buyUnit: 'botella',
          priceCup: 600,
          conversions: const [
            SupplyConversionDraft(recipeUnit: 'ml', unitsPerBuyUnit: 800),
          ],
        ),
      );
      await viewModel.load(initialSupplyId: plain.id);
      expect(viewModel.canUsePackage, isTrue);
      await viewModel.applyPackage(_oil.copyWith(count: 2));
      expect(viewModel.quantity, closeTo(2, 1e-9));
      viewModel.dispose();
    });
  });

  group('Editor de insumo (S52)', () {
    test('uno nuevo toma la unidad de guardado y el precio', () async {
      final viewModel = getIt<SupplyEditorViewModel>();
      await viewModel.init(null);
      viewModel.applyPackage(_oil);
      expect(viewModel.buyUnit, 'L');
      expect(viewModel.priceCup, 1125);
      viewModel.dispose();
    });

    test('uno existente conserva su unidad', () async {
      final supply = await getIt<CatalogRepository>().createSupply(
        name: 'Harina',
        buyUnit: 'lb',
        initialPriceCup: 500,
      );
      final viewModel = getIt<SupplyEditorViewModel>();
      await viewModel.init(supply.id);
      viewModel.applyPackage(
        const PackageOffer(content: 908, unit: 'g', totalCup: 1200),
      );
      expect(viewModel.buyUnit, 'lb');
      expect(viewModel.priceCup, 600);
      viewModel.dispose();
    });
  });

  for (final size in const [Size(320, 640), Size(360, 800)]) {
    testWidgets('la hoja por envase saca el precio en ${size.width.toInt()}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      PackageOffer? applied;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => AppButton.primary(
                label: 'Abrir',
                onPressed: () async =>
                    applied = await showPackagePriceSheet(context),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final apply = find.widgetWithText(AppButton, 'Usar este precio');
      expect(tester.widget<AppButton>(apply).onPressed, isNull);

      await enter(tester, find.text('0 ml'), ['8', '0', '0']);
      await enter(tester, find.byType(AppAmountField), ['9', '00']);
      expect(find.text('Sale a 1.125 CUP por L'), findsOneWidget);

      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(applied?.totalCup, 900);
      expect(applied?.content, 800);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('la hoja avisa del redondeo y no deja guardar precio cero', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => AppButton.primary(
              label: 'Abrir',
              onPressed: () => showPackagePriceSheet(context, buyUnit: 'ml'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppChip, 'kg'), findsNothing);

    await enter(tester, find.text('0 ml'), ['8', '0', '0']);
    await enter(tester, find.byType(AppAmountField), ['3', '00']);
    expect(find.textContaining('Se guardará como 0 CUP por ml'), findsOne);
    final apply = find.widgetWithText(AppButton, 'Usar este precio');
    expect(tester.widget<AppButton>(apply).onPressed, isNull);
  });

  testWidgets('el comparador dice qué oferta conviene en 320 de ancho', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const OfferCompareView()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Llena las dos ofertas'), findsOneWidget);

    // La lista es perezosa: cada tarjeta se llena cuando está en pantalla.
    Future<void> fill(
      String name,
      List<String> content,
      List<String> total,
    ) async {
      final card = find.ancestor(
        of: find.text(name),
        matching: find.byType(AppCard),
      );
      await tester.scrollUntilVisible(
        find.text(name),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await enter(
        tester,
        find.descendant(of: card, matching: find.text('0 ml')),
        content,
      );
      await enter(
        tester,
        find.descendant(of: card, matching: find.byType(AppAmountField)),
        total,
      );
    }

    await fill('Oferta A', ['8', '0', '0'], ['8', '00']);
    await fill('Oferta B', ['9', '0', '0'], ['9', '9', '0']);

    expect(find.text('Te conviene la oferta A'), findsOneWidget);
    expect(find.text('Cada L te sale 9% más barato'), findsOneWidget);
    // El cara a cara fijo muestra los dos precios aunque las tarjetas no entren.
    final duel = find.byType(StickyBottomBar);
    for (final price in ['1.000', '1.100']) {
      expect(
        find.descendant(of: duel, matching: find.text(price)),
        findsOneWidget,
      );
    }

    final kg = find.descendant(
      of: find.ancestor(
        of: find.text('Oferta B'),
        matching: find.byType(AppCard),
      ),
      matching: find.widgetWithText(AppChip, 'kg'),
    );
    await tester.ensureVisible(kg);
    await tester.pumpAndSettle();
    await tester.tap(kg);
    await tester.pumpAndSettle();
    expect(find.textContaining('no se miden igual'), findsOneWidget);
    expect(find.text('Te conviene'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('el sello marca solo a la ganadora (oscuro: $dark)', (
      tester,
    ) async {
      // Alto de sobra para tener las dos tarjetas construidas a la vez.
      await tester.binding.setSurfaceSize(const Size(320, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(const OfferCompareView(), dark: dark));
      await tester.pumpAndSettle();
      expect(find.text('Te conviene'), findsNothing);

      final cards = find.byType(PackageOfferFields);
      void set(int index, PackageOffer offer) =>
          tester.widget<PackageOfferFields>(cards.at(index)).onChanged(offer);
      Finder stampIn(String name) => find.descendant(
        of: find.ancestor(of: find.text(name), matching: find.byType(AppCard)),
        matching: find.text('Te conviene'),
      );

      set(
        0,
        const PackageOffer(
          count: 20,
          content: 800,
          unit: 'ml',
          totalCup: 18000,
        ),
      );
      set(
        1,
        const PackageOffer(
          count: 15,
          content: 900,
          unit: 'ml',
          totalCup: 15000,
        ),
      );
      await tester.pumpAndSettle();
      expect(stampIn('Oferta B'), findsOneWidget);
      expect(stampIn('Oferta A'), findsNothing);

      set(
        0,
        const PackageOffer(
          count: 20,
          content: 800,
          unit: 'ml',
          totalCup: 12000,
        ),
      );
      await tester.pumpAndSettle();
      expect(stampIn('Oferta A'), findsOneWidget);
      expect(stampIn('Oferta B'), findsNothing);

      // Empate: ninguna se destaca.
      set(
        1,
        const PackageOffer(
          count: 20,
          content: 800,
          unit: 'ml',
          totalCup: 12000,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Te conviene'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Insumos vacío ofrece comparar ofertas', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(body: SuppliesView())));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Comparar ofertas'), findsOneWidget);
  });
}
