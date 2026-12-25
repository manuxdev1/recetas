import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/settings/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/batch_detail/screens.dart';
import 'package:recetas/ui/screen/compare_versions/screens.dart';
import 'package:recetas/ui/screen/price_calculator/screens.dart';
import 'package:recetas/ui/screen/reports/screens.dart';
import 'package:recetas/ui/screen/settings/screens.dart';
import 'package:recetas/ui/screen/version_detail/screens.dart';
import 'package:recetas/ui/screen/version_editor/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

const String _v3 = 'ver_pol_v3';
const String _v2 = 'ver_pol_v2';
const String _t12 = 'batch_pol_12';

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
  late SettingsRepository settings;
  late CatalogRepository catalog;
  late BatchRepository batches;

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
    settings = getIt();
    catalog = getIt();
    batches = getIt();
    await settings.setNotificationPermission(
      AppNotificationPermissionState.denied,
    );
  });

  tearDown(resetDI);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(320, 2600),
    bool dark = false,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(home, dark: dark, textScale: textScale));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(
        find.descendant(
          of: find.byType(NumericKeypad),
          matching: find.text(digit),
        ),
      );
      await tester.pump();
    }
    await tap(tester, find.text('Listo'));
  }

  Future<void> turnOn(WidgetTester tester, {bool withMinutes = true}) =>
      tester.runAsync(() async {
        await settings.setHourlyValueCup(1500);
        if (!withMinutes) return;
        for (final id in [_v3, _v2]) {
          await catalog.updateVersionWorkMinutes(versionId: id, minutes: 180);
        }
        await batches.updateBatchWorkMinutes(batchId: _t12, minutes: 180);
      });

  final screens = <String, Widget Function()>{
    'versión': () => const VersionDetailView(versionId: _v3),
    'tanda': () => const BatchDetailView(batchId: _t12),
    'editor': () => const VersionEditorView(
      productId: 'prod_polvorones',
      baseVersionId: _v3,
    ),
    'comparar': () => const CompareVersionsView(
      productId: 'prod_polvorones',
      initialVersionIds: [_v3, _v2],
    ),
    'reportes': () => const ReportsView(),
    'calculadora': () => const PriceCalculatorView(initialVersionId: _v3),
  };

  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text)))
      text.data ?? text.textSpan!.toPlainText(),
  ];

  testWidgets('apagado, cada pantalla dice lo mismo aunque haya minutos', (
    tester,
  ) async {
    final before = <String, List<String>>{};
    for (final MapEntry(:key, :value) in screens.entries) {
      await show(tester, value());
      before[key] = texts(tester);
    }
    await turnOn(tester);
    await tester.runAsync(() => settings.setHourlyValueCup(0));
    for (final MapEntry(:key, :value) in screens.entries) {
      await show(tester, value());
      expect(find.byType(WorkTimeCard), findsNothing, reason: key);
      expect(texts(tester), before[key], reason: key);
    }
    // Encendido solo se agrega: no cambia nada de lo que ya decía.
    await tester.runAsync(() => settings.setHourlyValueCup(1500));
    for (final MapEntry(:key, :value) in screens.entries) {
      await show(tester, value());
      final now = texts(tester);
      expect(now.length, greaterThan(before[key]!.length), reason: key);
      for (final text in before[key]!) {
        expect(now.remove(text), isTrue, reason: '$key: $text');
      }
    }
  });

  testWidgets('Ajustes: se pone, se ve y con 0 se apaga', (tester) async {
    await show(tester, const SettingsView());
    expect(find.textContaining('Sin usar.'), findsOneWidget);
    await tap(tester, find.text('Lo que vale tu hora'));
    await type(tester, '500');
    expect(settings.current.hourlyValueCup, 500);
    expect(
      find.text('500 CUP. Solo para comparar: no cambia tu ganancia.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Lo que vale tu hora'));
    await type(tester, '0');
    expect(settings.current.hourlyValueCup, isNull);
    expect(find.textContaining('Sin usar.'), findsOneWidget);
  });

  testWidgets('versión: se anota ahí mismo y dice si cubre la hora', (
    tester,
  ) async {
    await turnOn(tester, withMinutes: false);
    await show(tester, screens['versión']!());
    expect(find.textContaining('Te sale a'), findsNothing);
    await tap(tester, find.byType(WorkTimeCard));
    await type(tester, '180');
    expect(find.text('Tu tiempo · 3 h'), findsOneWidget);
    expect(find.text('Te sale a +2.060 CUP la hora'), findsOneWidget);
    expect(find.text('Cubre tu hora (1.500 CUP)'), findsOneWidget);
    expect(
      (await tester.runAsync(
        () => catalog.getVersionsForProduct('prod_polvorones'),
      ))!.length,
      3,
    );

    await tester.runAsync(
      () => catalog.updateProductDefaultPrice(
        productId: 'prod_polvorones',
        priceCup: 0,
      ),
    );
    await settle(tester);
    expect(find.textContaining('Te sale a'), findsNothing);
    expect(find.textContaining('Pon el precio de venta'), findsOneWidget);
  });

  testWidgets('tanda: parte de la receta, y con lo vendido hasta ahora', (
    tester,
  ) async {
    await turnOn(tester, withMinutes: false);
    await tester.runAsync(
      () => catalog.updateVersionWorkMinutes(versionId: _v3, minutes: 180),
    );
    await show(tester, screens['tanda']!());
    expect(find.textContaining('Anota cuánto trabajaste'), findsOneWidget);
    await tap(tester, find.byType(WorkTimeCard));
    // Propone las 3 h de la receta; aceptar las guarda en la tanda.
    await tap(tester, find.text('Listo'));
    expect(find.text('Te sale a +1.268 CUP la hora'), findsOneWidget);
    expect(
      find.text('Te faltan 232 CUP por hora para llegar a 1.500 CUP'),
      findsOneWidget,
    );
    expect(
      find.text('Con lo vendido hasta ahora: todavía quedan 41 por vender.'),
      findsOneWidget,
    );

    await tester.runAsync(
      () =>
          batches.updateBatchWorkMinutes(batchId: 'batch_panq_6', minutes: 60),
    );
    await show(tester, const BatchDetailView(batchId: 'batch_panq_6'));
    expect(find.text('Todavía no hay ventas de esta tanda.'), findsOneWidget);
    expect(find.textContaining('Te faltan'), findsNothing);
  });

  testWidgets('el editor guarda el tiempo, también sin mostrarlo', (
    tester,
  ) async {
    await turnOn(tester);
    await tester.runAsync(() => settings.setHourlyValueCup(0));
    Future<List<int?>> minutes() async => [
      for (final v in (await tester.runAsync(
        () => catalog.getVersionsForProduct('prod_polvorones'),
      ))!)
        v.workMinutes,
    ];
    await show(tester, screens['editor']!());
    await tap(tester, find.byType(AppSavingButton));
    // Con tandas hechas se guarda como versión nueva, con sus 3 horas.
    expect(await minutes(), unorderedEquals([180, 180, 180, null]));

    await turnOn(tester, withMinutes: false);
    await show(tester, screens['editor']!());
    await tap(tester, find.byType(WorkTimeCard));
    await type(tester, '95');
    expect(find.text('Tu tiempo · 1 h 35 min'), findsOneWidget);
    await tap(tester, find.byType(AppSavingButton));
    expect(await minutes(), unorderedEquals([180, 180, 180, null, 95]));
  });

  testWidgets('comparar: solo si las elegidas tienen tiempo', (tester) async {
    await turnOn(tester);
    await show(tester, screens['comparar']!());
    expect(find.text('Por hora'), findsOneWidget);
    expect(find.text('+2.060'), findsOneWidget);
    await tester.runAsync(
      () => catalog.updateVersionWorkMinutes(versionId: _v2, minutes: 0),
    );
    await settle(tester);
    expect(find.text('Por hora'), findsNothing);
  });

  testWidgets('reportes: una sola cifra y de cuántas tandas sale', (
    tester,
  ) async {
    await turnOn(tester, withMinutes: false);
    await show(tester, const ReportsView());
    expect(find.textContaining('Ninguna tanda de estos días'), findsOneWidget);
    await turnOn(tester);
    await settle(tester);
    expect(find.text('Por hora de trabajo · 3 h'), findsOneWidget);
    expect(find.text('Te sale a +1.268 CUP la hora'), findsOneWidget);
    expect(
      find.textContaining('en 1 de las 3 tandas que hiciste'),
      findsOneWidget,
    );
    final l10n = AppLocalizations.of(tester.element(find.byType(ReportsView)));
    expect(
      l10n.workTimeReportNote(1, 1),
      startsWith('Con lo ganado hasta hoy en la única tanda que hiciste en '),
    );
  });

  testWidgets('calculadora: línea aparte que no mueve el precio', (
    tester,
  ) async {
    await turnOn(tester);
    await show(tester, screens['calculadora']!());
    // 1.500 × 3 h ÷ 100 = 45; (3.820 + 4.500) ÷ 100 = 83,2 → 85.
    final line = find.text(
      'Son 45 CUP más en cada unidad. Para cubrir también tu hora, '
      'véndela al menos a 85 CUP.',
    );
    expect(line, findsOneWidget);
    expect(find.text('Usar 100 CUP como precio de venta'), findsOneWidget);
    await tap(tester, find.byType(AppSavingButton));
    expect(line, findsOneWidget);
  });

  for (final on in [false, true]) {
    for (final (dark, scale) in [(false, 1.0), (true, 1.6), (false, 2.0)]) {
      testWidgets('cabe a 320, ${on ? 'encendido' : 'apagado'}, ×$scale', (
        tester,
      ) async {
        if (on) await turnOn(tester);
        for (final MapEntry(:key, :value) in {
          ...screens,
          'ajustes': () => const SettingsView(),
        }.entries) {
          await show(
            tester,
            value(),
            size: const Size(320, 640),
            dark: dark,
            textScale: scale,
          );
          expect(tester.takeException(), isNull, reason: key);
          final list = find.byType(Scrollable).first;
          for (var i = 0; i < 10; i++) {
            await tester.drag(list, const Offset(0, -250));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: key);
          }
        }
      });
    }
  }

  testWidgets('el teclado del tiempo cabe con letra grande', (tester) async {
    await turnOn(tester);
    await show(
      tester,
      screens['versión']!(),
      size: const Size(320, 640),
      textScale: 1.6,
    );
    final card = tester.widget<WorkTimeCard>(
      find.byType(WorkTimeCard, skipOffstage: false),
    );
    card.onTap!();
    await settle(tester);
    expect(find.byType(NumericKeypad), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
