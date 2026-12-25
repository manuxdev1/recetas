import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/settings/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/bake_advice/screens.dart';
import 'package:recetas/ui/screen/bake_ingredients/screens.dart';
import 'package:recetas/ui/screen/bake_plan/screens.dart';
import 'package:recetas/ui/screen/batches/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

const String _pol = 'prod_polvorones';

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
  late BakePlanRepository plans;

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
    await getIt<SettingsRepository>().setNotificationPermission(
      AppNotificationPermissionState.denied,
    );
    plans = getIt();
  });

  tearDown(resetDI);

  final now = DateTime.now();
  DateTime day(int offset) =>
      DateTime.utc(now.year, now.month, now.day + offset);

  Future<List<BakePlanItem>> planned(WidgetTester tester) async =>
      (await tester.runAsync(plans.getItems))!;

  Future<String> addOrder(WidgetTester tester, int units) async =>
      (await tester.runAsync(
        () => getIt<OrderRepository>().saveOrder(
          CustomerOrderDraft(
            customerName: 'María',
            dueDay: day(1),
            lines: [
              OrderLine(productId: _pol, units: units, unitPriceCup: 100),
            ],
          ),
        ),
      ))!;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(320, 1600),
    bool dark = false,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(home, dark: dark, textScale: textScale));
    await settle(tester);
  }

  Future<void> scrollThrough(WidgetTester tester) async {
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(scrollable, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  }

  testWidgets('desde Tandas: por qué hacer pan y hornearlo', (tester) async {
    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.text('Pan · 1 tanda'), findsOneWidget);
    await tap(tester, '¿Qué horneo hoy?');
    expect(find.byType(BakeAdviceView), findsOneWidget);
    expect(
      find.text(
        'Vendiste 16 en los 3 días que tuviste. Para vender solo te quedan 4, '
        'que ya pasaron los 3 días que dura.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tienes todo para hacerlo.'), findsOneWidget);
    expect(find.text('+512 CUP'), findsOneWidget);
    expect(
      find.text('Todavía te quedan 12 de hace 4 días o más, y dura 5 días.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tap(tester, 'Hornear 1 tanda');
    expect(find.byType(BakeIngredientsView), findsOneWidget);
    expect(await planned(tester), isEmpty);
  });

  testWidgets('si falta algo, primero el plan y hornear lo que alcanza', (
    tester,
  ) async {
    await addOrder(tester, 121);
    await show(tester, const BakeAdviceView());
    expect(
      find.text('Te faltan 80 para tus encargos · Mañana'),
      findsOneWidget,
    );
    expect(find.text('No te alcanza: Manteca.'), findsOneWidget);

    await tap(tester, 'Hornear ½ tanda');
    final draft = tester
        .widget<BakeIngredientsView>(find.byType(BakeIngredientsView))
        .draft;
    expect((draft.multiplier, draft.expectedUnits), (0.5, 50));

    await show(tester, const BakeAdviceView());
    await tester.tap(find.text('Agregar al plan').first);
    await settle(tester);
    expect(find.byType(BakePlanView), findsOneWidget);
    expect((await planned(tester)).single.versionId, 'ver_pol_v3');
    expect(find.text('Te falta 1 cosa'), findsOneWidget);
  });

  Future<void> dropBreadSales(WidgetTester tester) => tester.runAsync(
    () => getIt<LocalDatabaseDt>().db.delete(
      'sales',
      where: 'product_id = ?',
      whereArgs: ['prod_pan'],
    ),
  );

  testWidgets('si ya está en el plan lo dice y lleva a él', (tester) async {
    await tester.runAsync(
      () => getIt<OrderRepository>().saveOrder(
        CustomerOrderDraft(
          customerName: 'María',
          dueDay: day(1),
          lines: const [
            OrderLine(productId: 'prod_pan', units: 30, unitPriceCup: 60),
          ],
        ),
      ),
    );
    await show(tester, const BakeAdviceView());
    await tap(tester, 'Agregar al plan');
    expect(find.byType(BakePlanView), findsOneWidget);
    expect(await planned(tester), hasLength(1));

    for (final (dark, scale) in [(false, 1.0), (true, 2.0)]) {
      await show(tester, const BakeAdviceView(), dark: dark, textScale: scale);
      expect(find.text('Hoy no te hace falta hornear'), findsNothing);
      expect(find.text('Ya lo tienes en tu plan'), findsOneWidget);
      expect(find.text('1 cosa por hornear'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tap(tester, 'Abrir «Voy a hornear»');
    expect(find.byType(BakePlanView), findsOneWidget);

    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.text('Ya lo tienes en tu plan'), findsOneWidget);
    expect(find.text('Hoy no te hace falta hornear'), findsNothing);
  });

  testWidgets('con el plan vacío y nada que hacer, no hace falta hornear', (
    tester,
  ) async {
    await dropBreadSales(tester);
    await show(tester, const BakeAdviceView());
    expect(find.text('Hoy no te hace falta hornear'), findsOneWidget);
    expect(find.text('Abrir «Voy a hornear»'), findsNothing);
    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.text('Hoy no te hace falta hornear'), findsOneWidget);
    expect(find.text('Ya lo tienes en tu plan'), findsNothing);
  });

  testWidgets('sin precio, perdiendo y sin datos lo dice', (tester) async {
    final db = getIt<LocalDatabaseDt>();
    Future<void> price(int cup) => tester.runAsync(
      () => db.db.update(
        'products',
        {'default_price_cup': cup},
        where: 'id = ?',
        whereArgs: ['prod_pan'],
      ),
    );
    await price(0);
    await show(tester, const BakeAdviceView());
    expect(find.text('Sin precio: no sabemos cuánto te deja.'), findsOneWidget);
    await price(30);
    await show(tester, const BakeAdviceView());
    expect(find.text('−88 CUP'), findsOneWidget);
    expect(
      find.text('Ojo: con los precios de hoy pierdes dinero.'),
      findsOneWidget,
    );

    await tester.runAsync(db.clearAllData);
    await show(tester, const BakeAdviceView());
    expect(find.text('Todavía no te podemos aconsejar'), findsOneWidget);
    expect(find.textContaining('Crea una receta'), findsOneWidget);
    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.text('¿Qué horneo hoy?'), findsNothing);
    expect(find.text('Voy a hornear'), findsOneWidget);
  });

  testWidgets('si falla la lectura lo dice y Tandas sigue', (tester) async {
    await tester.runAsync(
      () => getIt<LocalDatabaseDt>().db.execute('DROP TABLE orders'),
    );
    await show(tester, const BakeAdviceView());
    expect(find.text('Hoy no te hace falta hornear'), findsNothing);
    expect(find.byType(AppEmptyState), findsNothing);
    expect(find.text('Reintentar'), findsOneWidget);

    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.text('Mira qué te conviene hacer'), findsOneWidget);
    expect(find.text('Terminadas'), findsOneWidget);
  });

  testWidgets('al volver a la app el consejo se actualiza', (tester) async {
    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.text('Pan · 1 tanda'), findsOneWidget);
    // Sin pasar por el repositorio, para que solo lo note al volver.
    await dropBreadSales(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(find.text('Pan · 1 tanda'), findsNothing);
  });

  for (final (dark, scale) in [(false, 1.0), (true, 1.6), (false, 2.0)]) {
    testWidgets('cabe a 320 de ancho, letra ×$scale', (tester) async {
      await addOrder(tester, 999);
      for (final home in <Widget>[
        const BakeAdviceView(),
        const Scaffold(body: BatchesView()),
      ]) {
        await show(
          tester,
          home,
          size: const Size(320, 640),
          dark: dark,
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: '$home');
        await scrollThrough(tester);
        expect(tester.takeException(), isNull, reason: '$home');
      }
    });
  }
}
