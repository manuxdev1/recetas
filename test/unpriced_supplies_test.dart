import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/quick_purchase/screens.dart';
import 'package:recetas/ui/screen/shopping_list/screens.dart';
import 'package:recetas/ui/screen/supplies/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

/// Un insumo sin precio no cuesta 0: se dice que falta y nunca se guarda así.
void main() {
  late CatalogRepository catalog;
  late Supply cinnamon;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    catalog = getIt<CatalogRepository>();
    cinnamon = await catalog.saveSupply(
      const SupplyDraft(
        name: 'Canela',
        buyUnit: 'kg',
        priceCup: 0,
        conversions: [],
        minStock: 1,
      ),
    );
  });

  tearDown(resetDI);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> show(WidgetTester tester, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(320, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        navigatorKey: StackedService.navigatorKey,
        onGenerateRoute: StackedRouter().onGenerateRoute,
        home: home,
      ),
    );
    await settle(tester);
  }

  Future<void> addFlour(WidgetTester tester) => tester.runAsync(
    () => catalog.saveSupply(
      const SupplyDraft(
        name: 'Harina',
        buyUnit: 'lb',
        priceCup: 100,
        conversions: [],
        minStock: 2,
      ),
    ),
  );

  testWidgets('Insumos dice «Sin precio» y no compara', (tester) async {
    await show(tester, const Scaffold(body: SuppliesView()));
    if (find.text('Sin precio').evaluate().isEmpty) {
      await tester.tap(find.text('Precios'));
      await settle(tester);
    }
    expect(find.text('Canela'), findsOneWidget);
    expect(find.text('Sin precio'), findsOneWidget);
    expect(find.text('igual'), findsNothing);
    expect(find.textContaining('0 /kg', findRichText: true), findsNothing);
  });

  testWidgets('Para comprar no suma como 0 lo que no tiene precio', (
    tester,
  ) async {
    await show(tester, const ShoppingListView());
    expect(find.text('Sin precio'), findsOneWidget);
    expect(find.textContaining('≈', findRichText: true), findsNothing);
    expect(find.textContaining('a 0'), findsNothing);
    expect(find.textContaining('Falta el precio de 1'), findsOneWidget);

    await addFlour(tester);
    await settle(tester);
    expect(find.textContaining('≈ 400', findRichText: true), findsNWidgets(2));
    expect(find.textContaining('Falta el precio de 1'), findsOneWidget);

    // El aviso habla de lo mismo que el total: lo marcado.
    await tester.tap(find.textContaining('Harina', findRichText: true));
    await settle(tester);
    expect(find.textContaining('Falta el precio'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('anotar la compra pide cuánto pagó y nunca guarda 0', (
    tester,
  ) async {
    await show(tester, const Scaffold());
    unawaited(
      StackedService.navigatorKey!.currentState!.pushNamed(
        Routes.shoppingListView,
      ),
    );
    await settle(tester);
    await tester.tap(find.textContaining('Canela', findRichText: true));
    await settle(tester);
    await tester.tap(find.text('Anotar 1 compra'));
    await settle(tester);
    expect(find.byType(QuickPurchaseView), findsOneWidget);
    expect(find.text('Guardar compra'), findsNothing);

    // Cerrar el teclado en 0 no guarda nada.
    await tester.tap(find.text('Pon cuánto pagaste'));
    await tester.pumpAndSettle();
    expect(find.byType(NumericKeypad), findsOneWidget);
    expect(find.textContaining('antes'), findsNothing);
    await tester.tap(find.text('Listo'));
    await settle(tester);
    var detail = await tester.runAsync(
      () => catalog.getSupplyDetail(cinnamon.id),
    );
    expect(detail!.purchases, isEmpty);

    await tester.tap(find.text('Pon cuánto pagaste'));
    await tester.pumpAndSettle();
    final keypad = find.byType(NumericKeypad);
    for (final key in ['9', '0', '0']) {
      await tester.tap(find.descendant(of: keypad, matching: find.text(key)));
      await tester.pump();
    }
    await tester.tap(find.text('Listo'));
    await settle(tester);
    await tester.tap(find.text('Guardar compra'));
    await settle(tester);
    detail = await tester.runAsync(() => catalog.getSupplyDetail(cinnamon.id));
    expect(detail!.purchases.single.totalPaidCup, 900);
    expect(detail.supply.lastPriceCup, 900);
  });
}
