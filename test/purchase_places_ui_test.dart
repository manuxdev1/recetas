import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/offer_compare/screens.dart';
import 'package:recetas/ui/screen/quick_purchase/screens.dart';
import 'package:recetas/ui/screen/shopping_list/screens.dart';
import 'package:recetas/ui/screen/supply_detail/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

Widget _app(Widget home, {bool dark = false, double textScale = 1}) =>
    MaterialApp(
      locale: const Locale('es'),
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      navigatorKey: StackedService.navigatorKey,
      onGenerateRoute: StackedRouter().onGenerateRoute,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

void main() {
  late CatalogRepository catalog;

  setUpAll(() async {
    sqfliteFfiInit();
    // Con la letra de verdad: la de las pruebas es el doble de ancha.
    final font = FontLoader('BricolageGrotesque')
      ..addFont(rootBundle.load('assets/fonts/BricolageGrotesque.ttf'));
    await font.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await getIt<OnboardingRepository>().startWithSampleData();
    catalog = getIt();
  });

  tearDown(resetDI);

  /// Deja avanzar la base y la pantalla sin que se acabe el «Deshacer».
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> settle(WidgetTester tester) async {
    await frames(tester);
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(320, 640),
    bool dark = false,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(home, dark: dark, textScale: textScale));
    await settle(tester);
  }

  /// Abre [route] encima de una pantalla vacía, para poder cerrarla.
  Future<void> push(WidgetTester tester, String route, Object arguments) async {
    await show(tester, const Scaffold(body: Text('Antes')));
    unawaited(
      StackedService.navigatorKey!.currentState!.pushNamed(
        route,
        arguments: arguments,
      ),
    );
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, List<String> keys) async {
    final keypad = find.byType(NumericKeypad);
    for (final key in keys) {
      await tester.tap(find.descendant(of: keypad, matching: find.text(key)));
      await tester.pump();
    }
    await tester.tap(find.descendant(of: keypad, matching: find.text('Listo')));
    await settle(tester);
  }

  Future<List<SupplyPurchaseRecord>> purchases(
    WidgetTester tester,
    String supplyId,
  ) async => (await tester.runAsync(
    () => catalog.getSupplyDetail(supplyId),
  ))!.purchases;

  Future<void> buy(
    WidgetTester tester,
    String supplyId,
    int total,
    String place, {
    int daysAgo = 0,
  }) async => tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final supply = (await catalog.getSupplyDetail(supplyId))!.supply;
    final saved = await catalog.recordSupplyPurchase(
      SupplyPurchaseDraft(
        supplyId: supplyId,
        quantity: 1,
        unit: supply.buyUnit,
        totalPaidCup: total,
        place: place,
      ),
    );
    if (daysAgo == 0) return;
    final day = DateTime.now();
    await getIt<LocalDatabaseDt>().db.update(
      'supply_purchases',
      {
        'purchased_at': DateTime(
          day.year,
          day.month,
          day.day - daysAgo,
          12,
        ).millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [saved.purchaseId],
    );
  });

  final save = find.widgetWithText(AppButton, 'Guardar compra');
  final done = find.widgetWithText(AppButton, 'Listo');

  testWidgets('un toque doble guarda una compra y el botón pasa a Listo', (
    tester,
  ) async {
    await push(
      tester,
      Routes.quickPurchaseView,
      const QuickPurchaseViewArguments(initialSupplyId: 'sup_eggs'),
    );
    final before = await purchases(tester, 'sup_eggs');
    await tester.tap(save);
    await tester.tap(save);
    await frames(tester);
    expect(await purchases(tester, 'sup_eggs'), hasLength(before.length + 1));
    expect(save, findsNothing);

    // «Deshacer» sale encima del botón, no sobre él.
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.tap(done);
    await frames(tester);
    expect(find.byType(QuickPurchaseView), findsNothing);
    expect(find.text('Antes'), findsOneWidget);
    expect(await purchases(tester, 'sup_eggs'), hasLength(before.length + 1));

    // Y sigue sirviendo con la pantalla ya cerrada.
    await tester.tap(find.text('Deshacer'));
    await settle(tester);
    expect(await purchases(tester, 'sup_eggs'), hasLength(before.length));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deshacer devuelve Guardar, y cambiar algo también', (
    tester,
  ) async {
    await show(tester, const QuickPurchaseView(initialSupplyId: 'sup_eggs'));
    await tester.tap(save);
    await settle(tester);
    expect(find.text('¿Dónde lo compraste?'), findsNothing);
    await tester.tap(find.text('Deshacer'));
    await settle(tester);
    expect(save, findsOneWidget);
    expect(await purchases(tester, 'sup_eggs'), hasLength(1));

    await tester.tap(save);
    await settle(tester);
    expect(done, findsOneWidget);
    await tap(tester, find.byIcon(Symbols.add_rounded).at(1));
    expect(save, findsOneWidget);
    expect(find.text('¿Dónde lo compraste?'), findsOneWidget);
  });

  testWidgets('anota el sitio, lo ofrece después y se puede quitar', (
    tester,
  ) async {
    await show(tester, const QuickPurchaseView(initialSupplyId: 'sup_eggs'));
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'La Cuevita');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    await tester.tap(save);
    await settle(tester);
    expect(find.text('Dónde: La Cuevita'), findsOneWidget);
    expect((await purchases(tester, 'sup_eggs')).first.place, 'La Cuevita');

    await show(tester, const Scaffold());
    await show(tester, const QuickPurchaseView(initialSupplyId: 'sup_flour'));
    final chip = find.widgetWithText(AppChip, 'La Cuevita');
    await tap(tester, chip);
    expect(tester.widget<AppChip>(chip).selected, isTrue);
    expect(find.widgetWithText(TextField, 'La Cuevita'), findsOneWidget);
    await tap(tester, chip);
    expect(tester.widget<AppChip>(chip).selected, isFalse);
    expect(find.widgetWithText(TextField, 'La Cuevita'), findsNothing);
  });

  testWidgets('en serie el sitio se queda puesto y Listo sale al final', (
    tester,
  ) async {
    await show(
      tester,
      const QuickPurchaseView(queuedSupplyIds: ['sup_eggs', 'sup_butter']),
    );
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'La Cuevita');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    await tester.tap(save);
    await settle(tester);
    expect(find.text('Compra 2 de 2'), findsOneWidget);
    expect(done, findsNothing);
    expect(await purchases(tester, 'sup_butter'), hasLength(1));
    final chip = find.widgetWithText(AppChip, 'La Cuevita');
    expect(tester.widget<AppChip>(chip).selected, isTrue);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await settle(tester);
    expect(done, findsOneWidget);
    expect((await purchases(tester, 'sup_butter')).first.place, 'La Cuevita');
  });

  // Los mismos pasos y números que se dan para revisar en el simulador.
  testWidgets('con los datos de ejemplo: huevos en dos sitios', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await show(tester, const QuickPurchaseView(initialSupplyId: 'sup_eggs'));
    // La última vez compró 20.
    await tap(tester, find.text('20'));
    await type(tester, ['1']);
    await tap(tester, find.text('90').first);
    await type(tester, ['1', '00']);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Mercado');
    await settle(tester);
    await tester.tap(save);
    await settle(tester);
    await tap(tester, find.text('100').first);
    await type(tester, ['8', '0']);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'La Cuevita');
    await settle(tester);
    await tester.tap(save);
    await settle(tester);

    await show(tester, const Scaffold());
    await show(tester, const ShoppingListView());
    expect(find.text('Hay 14 u · mínimo 15'), findsOneWidget);
    expect(find.text('≈ 1.280'), findsOneWidget);
    expect(find.text('Más barato en La Cuevita, hoy'), findsOneWidget);
    expect(find.text('Huevos · 16 u', findRichText: true), findsOneWidget);
    await tester.tap(find.byIcon(Symbols.share_rounded));
    await tester.pump();
    expect(copied, contains('• Huevos: ~16 u (La Cuevita)'));
    expect(copied, contains(RegExp(r'• Manteca: ~[\d,]+ L(\n|$)')));

    await show(tester, const Scaffold());
    await show(
      tester,
      const SupplyDetailView(supplyId: 'sup_eggs'),
      size: const Size(320, 2600),
    );
    expect(find.text('DÓNDE TE SALIÓ MEJOR'), findsOneWidget);
    expect(find.text('80 CUP / u · hoy'), findsOneWidget);
    expect(find.text('20 CUP menos que el más caro'), findsOneWidget);
    expect(find.text('100 CUP / u · hoy'), findsOneWidget);
    expect(find.text('El más caro'), findsOneWidget);
    expect(find.text('Dónde: La Cuevita'), findsOneWidget);
    expect(find.text('Dónde: Mercado'), findsOneWidget);
  });

  testWidgets('S51 no dice «más barato» de un precio viejo', (tester) async {
    await buy(tester, 'sup_eggs', 50, 'La Cuevita', daysAgo: 45);
    await buy(tester, 'sup_eggs', 100, 'Mercado', daysAgo: 1);
    await show(
      tester,
      const SupplyDetailView(supplyId: 'sup_eggs'),
      size: const Size(320, 2600),
    );
    expect(find.text('50 CUP / u · hace 45 días'), findsOneWidget);
    expect(find.text('100 CUP / u · ayer'), findsOneWidget);
    expect(find.text('Precio viejo'), findsOneWidget);
    expect(find.textContaining('más de 30 días'), findsOneWidget);
    expect(find.text('Más barato'), findsNothing);
    expect(find.text('El más caro'), findsNothing);
  });

  group('del comparador a Compré', () {
    Future<void> compare(
      WidgetTester tester,
      PackageOffer a,
      PackageOffer b,
    ) async {
      await show(tester, const OfferCompareView());
      final viewModel = tester
          .widget<PackageOfferFields>(find.byType(PackageOfferFields).first)
          .onChanged;
      viewModel(a);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Oferta B'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      tester
          .widget<PackageOfferFields>(find.byType(PackageOfferFields).last)
          .onChanged(b);
      await tester.pumpAndSettle();
    }

    final record = find.text('Anotar esta compra');
    const twoKilos = PackageOffer(content: 2, unit: 'kg', totalCup: 2000);
    const oneKilo = PackageOffer(content: 1, unit: 'kg', totalCup: 1200);

    testWidgets('pasa los kilos a libras', (tester) async {
      await compare(tester, twoKilos, twoKilos);
      expect(record, findsNothing);
      await show(tester, const Scaffold());

      await compare(tester, twoKilos, oneKilo);
      expect(find.text('Te conviene la oferta A'), findsOneWidget);
      await tester.tap(record);
      await settle(tester);
      await tap(tester, find.widgetWithText(AppChip, 'Harina'));
      expect(find.byType(QuickPurchaseView), findsOneWidget);
      expect(find.text('4,41'), findsOneWidget);
      expect(find.text('2.000'), findsOneWidget);
      expect(find.text('454'), findsOneWidget);
      expect(find.text('Bajó 17%'), findsOneWidget);
      expect(
        find.text('+4,41 lb al almacén · tendrás 8,91 lb'),
        findsOneWidget,
      );
      await tester.tap(save);
      await settle(tester);
      final saved = (await purchases(tester, 'sup_flour')).first;
      expect(saved.quantity, closeTo(4.4092, 1e-9));
      expect(saved.unit, 'lb');
      expect(saved.totalPaidCup, 2000);
    });

    testWidgets('pregunta si no sabe pasar la medida', (tester) async {
      await compare(tester, twoKilos, oneKilo);
      await tester.tap(record);
      await settle(tester);
      await tap(tester, find.widgetWithText(AppChip, 'Vainilla'));
      expect(find.byType(QuickPurchaseView), findsNothing);
      expect(
        find.text('Vainilla se compra por botella. ¿Cuánto es todo junto?'),
        findsOneWidget,
      );
      // Sin respuesta no sigue.
      await tester.tapAt(const Offset(160, 10));
      await settle(tester);
      expect(find.byType(NumericKeypad), findsNothing);
      expect(find.byType(QuickPurchaseView), findsNothing);

      await tester.tap(record);
      await settle(tester);
      await tap(tester, find.widgetWithText(AppChip, 'Vainilla'));
      await type(tester, ['4']);
      expect(find.byType(QuickPurchaseView), findsOneWidget);
      await tester.tap(save);
      await settle(tester);
      final saved = (await purchases(tester, 'sup_vanilla')).first;
      expect(saved.quantity, 4);
      expect(saved.unitPriceCup, 500);
    });

    testWidgets('crea el insumo con la unidad y el precio de la oferta', (
      tester,
    ) async {
      await compare(tester, twoKilos, oneKilo);
      await tester.tap(record);
      await settle(tester);
      await tap(tester, find.text('Nuevo insumo'));
      await tester.enterText(find.byType(TextField), 'Leche en polvo');
      await tester.pumpAndSettle();
      await tap(tester, find.widgetWithText(AppButton, 'Guardar'));
      expect(find.byType(QuickPurchaseView), findsOneWidget);
      await tester.tap(save);
      await settle(tester);
      final milk = (await tester.runAsync(
        catalog.getAllSupplies,
      ))!.singleWhere((s) => s.name == 'Leche en polvo');
      expect(milk.buyUnit, 'kg');
      expect(milk.lastPriceCup, 1000);
      expect(milk.stockQuantity, 2);
    });

    testWidgets('el botón cabe con letra grande en 320 × 640', (tester) async {
      await show(tester, const OfferCompareView(), textScale: 2);
      final fields = tester.widget<PackageOfferFields>(
        find.byType(PackageOfferFields).first,
      );
      fields.onChanged(twoKilos);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Oferta B'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      tester
          .widget<PackageOfferFields>(find.byType(PackageOfferFields).last)
          .onChanged(oneKilo);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ListView)).height, greaterThan(200));
      await tester.tap(record);
      await settle(tester);
      expect(find.text('¿Qué compraste?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.6, 2.0]) {
      testWidgets('todo cabe en 320 (letra ×$scale, oscuro: $dark)', (
        tester,
      ) async {
        const long = 'Mercado agropecuario de 19 y 42, Marianao';
        await buy(tester, 'sup_eggs', 100, long, daysAgo: 12);
        await buy(tester, 'sup_eggs', 80, 'La Cuevita', daysAgo: 1);
        await buy(tester, 'sup_eggs', 60, 'José', daysAgo: 50);
        for (final screen in <Widget>[
          const QuickPurchaseView(initialSupplyId: 'sup_eggs'),
          const ShoppingListView(),
          const SupplyDetailView(supplyId: 'sup_eggs'),
        ]) {
          await show(tester, const Scaffold());
          await show(tester, screen, dark: dark, textScale: scale);
          expect(tester.takeException(), isNull);
          final list = find.byType(Scrollable).first;
          for (var i = 0; i < 6; i++) {
            await tester.drag(list, const Offset(0, -350));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  }
}
