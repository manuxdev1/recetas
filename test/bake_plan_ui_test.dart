import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/settings/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/bake_ingredients/screens.dart';
import 'package:recetas/ui/screen/bake_oven/screens.dart';
import 'package:recetas/ui/screen/bake_plan/screens.dart';
import 'package:recetas/ui/screen/batches/screens.dart';
import 'package:recetas/ui/screen/order_detail/screens.dart';
import 'package:recetas/ui/screen/quick_purchase/screens.dart';
import 'package:recetas/ui/screen/record_batch/screens.dart';
import 'package:recetas/ui/screen/shopping_list/screens.dart';
import 'package:recetas/ui/screen/supply_editor/screens.dart';
import 'package:recetas/ui/screen/version_detail/screens.dart';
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

  Future<void> plan(WidgetTester tester, List<(String, double)> items) async =>
      tester.runAsync(
        () => plans.addItems([
          for (final (version, multiplier) in items)
            BakePlanItemDraft(versionId: version, multiplier: multiplier),
        ]),
      );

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

  testWidgets('de Tandas al plan: elegir, tamaño, día y listo', (tester) async {
    await show(tester, const Scaffold(body: BatchesView()));
    expect(find.textContaining('Anota lo que harás'), findsOneWidget);
    await tap(tester, 'Voy a hornear');
    expect(find.text('¿Qué vas a hornear?'), findsOneWidget);

    await tap(tester, 'Agregar algo');
    await tap(tester, 'Polvorones');
    await tap(tester, '×2');
    await tap(tester, 'Mañana');
    await tap(tester, 'Agregar');

    final item = (await planned(tester)).single;
    // La mejor versión ya venía elegida.
    expect((item.versionId, item.units, item.day), ('ver_pol_v3', 200, day(1)));
    expect(find.text('2 tandas · 200 polvorones'), findsOneWidget);
    expect(find.text('Mañana'), findsOneWidget);

    await tester.tap(find.byTooltip('Atrás').last);
    await settle(tester);
    expect(find.text('1 cosa por hornear'), findsOneWidget);
  });

  testWidgets('cambiar, quitar y deshacer', (tester) async {
    await plan(tester, [('ver_pol_v3', 1)]);
    await show(tester, const BakePlanView());
    await tester.tap(find.byIcon(Symbols.edit_rounded));
    await settle(tester);
    await tap(tester, '×½');
    await tap(tester, 'Guardar');
    expect(find.text('½ tanda · 50 polvorones'), findsOneWidget);

    await tester.tap(find.byIcon(Symbols.edit_rounded));
    await settle(tester);
    await tap(tester, 'Quitar de la lista');
    expect(await planned(tester), isEmpty);
    await tap(tester, 'Deshacer');
    expect((await planned(tester)).single.units, 50);
  });

  testWidgets('aceptar el mismo día en el calendario no lo borra', (
    tester,
  ) async {
    await tester.runAsync(
      () => plans.addItems([
        BakePlanItemDraft(versionId: 'ver_pol_v3', day: day(4)),
      ]),
    );
    await show(tester, const BakePlanView());
    await tester.tap(find.byIcon(Symbols.edit_rounded));
    await settle(tester);
    await tester.tap(find.byIcon(Symbols.calendar_month_rounded));
    await settle(tester);
    await tap(tester, 'ACEPTAR');
    await tap(tester, 'Guardar');
    expect((await planned(tester)).single.day, day(4));

    // Tocar Hoy dos veces sí lo quita: el día es opcional.
    await tester.tap(find.byIcon(Symbols.edit_rounded));
    await settle(tester);
    await tap(tester, 'Hoy');
    await tap(tester, 'Hoy');
    await tap(tester, 'Guardar');
    expect((await planned(tester)).single.day, isNull);
  });

  testWidgets('si no puede leer las recetas lo dice', (tester) async {
    await show(tester, const BakePlanView());
    await tester.runAsync(
      () => getIt<LocalDatabaseDt>().db.execute('DROP TABLE recipe_stages'),
    );
    await tester.runAsync(
      () =>
          getIt<LocalDatabaseDt>().db.execute('DROP TABLE recipe_ingredients'),
    );
    await tap(tester, 'Agregar algo');
    expect(find.text('No se pudo hacer. Inténtalo otra vez.'), findsOneWidget);
  });

  testWidgets('del encargo al plan, sin sugerirlo dos veces', (tester) async {
    final orderId = await addOrder(tester, 121);
    await show(tester, OrderDetailView(orderId: orderId));
    await tap(tester, 'Planear lo que falta hornear');
    expect(find.text('Te falta hornear 80 polvorones'), findsOneWidget);
    expect(find.text('Para tus encargos · Mañana'), findsOneWidget);

    await tap(tester, 'Agregar 1 tanda (100 u)');
    expect(find.textContaining('Te falta hornear'), findsNothing);
    expect(find.text('1 tanda · 100 polvorones'), findsOneWidget);
  });

  testWidgets('hornear sale a su tamaño y solo se va del plan al empezar', (
    tester,
  ) async {
    await plan(tester, [('ver_pol_v3', 2)]);
    await show(tester, const BakePlanView());
    await tap(tester, 'Hornear');
    final view = tester.widget<BakeIngredientsView>(
      find.byType(BakeIngredientsView),
    );
    expect((view.draft.multiplier, view.draft.expectedUnits), (2, 200));
    StackedService.navigatorKey!.currentState!.pop();
    await settle(tester);
    expect(await planned(tester), hasLength(1));

    await show(tester, BakeOvenView(draft: view.draft, inheritedStages: false));
    await tester.tap(find.textContaining('Meter al horno'));
    await settle(tester);
    expect(await planned(tester), isEmpty);
    final batch = (await tester.runAsync(
      getIt<BatchRepository>().getAllBatches,
    ))!.firstWhere((b) => b.status == BatchStatus.baking);
    expect(batch.expectedUnits, 200);
  });

  testWidgets('«Ya lo hice» desde el plan', (tester) async {
    await plan(tester, [('ver_panq_v2', 0.5)]);
    await show(tester, const BakePlanView());
    await tap(tester, 'Ya lo hice');
    expect(find.byType(RecordBatchView), findsOneWidget);
    expect(await planned(tester), hasLength(1));
    await tester.tap(
      find.descendant(
        of: find.byType(StickyBottomBar).last,
        matching: find.byType(AppButton),
      ),
    );
    await settle(tester);
    expect(await planned(tester), isEmpty);
  });

  testWidgets('qué comprar: lo exacto, copiado y anotado', (tester) async {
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
    await plan(tester, [('ver_pol_v3', 2), ('ver_panq_v2', 1)]);
    await show(tester, const BakePlanView());
    expect(find.text('Te faltan 3 cosas'), findsOneWidget);
    expect(find.text('≈ 2.715 CUP'), findsOneWidget);

    await tap(tester, 'Ver qué comprar');
    expect(find.text('Necesitas 5,2 lb · hay 4,5'), findsOneWidget);
    expect(find.text('Harina · 0,7 lb', findRichText: true), findsOneWidget);
    expect(find.text('Esto ya te alcanza'), findsOneWidget);
    expect(find.textContaining('3 tandas de lo que más'), findsNothing);

    await tester.tap(find.byIcon(Symbols.share_rounded));
    await tester.pump();
    expect(copied, contains('• Harina: 0,7 lb'));
    expect(copied, contains('• Huevos: 1 u'));
    expect(copied, isNot(contains('Azúcar')));

    // El aviso de «copiada» tapa el botón un momento.
    Future<void> waitSnack() async {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    }

    await waitSnack();

    // Cada compra trae la cantidad del plan y lo que falta se recalcula.
    for (final text in ['Harina · 0,7 lb', 'Huevos · 1 u']) {
      await tester.tap(find.text(text, findRichText: true));
      await tester.pumpAndSettle();
    }
    await tap(tester, 'Anotar 2 compras');
    expect(find.byType(QuickPurchaseView), findsOneWidget);
    await tap(tester, 'Guardar compra');
    await waitSnack();
    await tap(tester, 'Guardar compra');
    final stock = {
      for (final supply in (await tester.runAsync(
        getIt<CatalogRepository>().getAllSupplies,
      ))!)
        supply.name: supply.stockQuantity,
    };
    expect(stock['Harina'], closeTo(5.2, 1e-9));
    expect(stock['Huevos'], 13);

    StackedService.navigatorKey!.currentState!.popUntil(
      (route) => route.isFirst,
    );
    await settle(tester);
    expect(find.text('Te falta 1 cosa'), findsOneWidget);
    expect(find.text('≈ 2.240 CUP'), findsOneWidget);
  });

  testWidgets('la medida que no se sabe pasar se avisa y se arregla', (
    tester,
  ) async {
    await tester.runAsync(
      () => getIt<LocalDatabaseDt>().db.update(
        'recipe_ingredients',
        {'unit': 'paquete'},
        where: 'version_id = ? AND supply_id = ?',
        whereArgs: ['ver_pan_v1', 'sup_flour'],
      ),
    );
    await plan(tester, [('ver_pan_v1', 1)]);
    await show(tester, const BakePlanView());
    expect(find.text('Tienes todo'), findsNothing);
    expect(find.textContaining('Revisa la medida de 1'), findsOneWidget);
    await tap(tester, 'Ver qué comprar');
    expect(find.textContaining('La receta pide 0,6 paquete'), findsOneWidget);
    await tap(tester, 'Harina · revisa la medida');
    expect(find.byType(SupplyEditorView), findsOneWidget);
  });

  testWidgets('tienes todo', (tester) async {
    await plan(tester, [('ver_pan_v1', 1)]);
    await show(tester, const BakePlanView());
    expect(find.text('Tienes todo'), findsOneWidget);
    await tap(tester, 'Ver qué comprar');
    expect(find.textContaining('alcanza para todo'), findsOneWidget);
  });

  testWidgets('Para comprar sin plan sigue igual y con plan deja elegir', (
    tester,
  ) async {
    await show(tester, const ShoppingListView());
    expect(find.text('Lo que está por debajo del mínimo'), findsOneWidget);
    expect(find.byType(AppSegmentedControl<bool>), findsNothing);

    await plan(tester, [('ver_pol_v3', 2)]);
    await settle(tester);
    expect(find.text('Lo que está por debajo del mínimo'), findsOneWidget);
    await tap(tester, 'Para hornear');
    expect(find.text('Lo justo para lo que vas a hornear'), findsOneWidget);
    await tap(tester, 'Voy a hornear');
    expect(find.byType(BakePlanView), findsOneWidget);
  });

  testWidgets('borrar una versión planeada lo avisa', (tester) async {
    final version = (await tester.runAsync(
      () => getIt<CatalogRepository>().cloneVersionWithNote(
        baseVersionId: 'ver_pol_v3',
        changeNote: 'Prueba',
      ),
    ))!;
    await plan(tester, [(version.id, 1)]);
    await show(tester, VersionDetailView(versionId: version.id));
    await tap(tester, 'Borrar versión');
    expect(
      find.textContaining('También se quita de «Voy a hornear»'),
      findsOneWidget,
    );
  });

  for (final (dark, scale) in [(false, 1.0), (true, 1.6), (false, 2.0)]) {
    testWidgets('cabe a 320 de ancho, letra ×$scale', (tester) async {
      const size = Size(320, 640);
      await addOrder(tester, 400);
      await show(
        tester,
        const BakePlanView(),
        size: size,
        dark: dark,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await scrollThrough(tester);

      await plan(tester, [('ver_pol_v3', 1.5), ('ver_panq_v2', 2)]);
      await settle(tester);
      await scrollThrough(tester);
      await tap(tester, 'Agregar algo');
      await tap(tester, 'Polvorones');
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final home in <Widget>[
        const ShoppingListView(forPlan: true),
        const ShoppingListView(),
        const Scaffold(body: BatchesView()),
      ]) {
        await show(tester, home, size: size, dark: dark, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$home');
        await scrollThrough(tester);
      }
    });
  }
}
