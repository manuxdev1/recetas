import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/settings/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/bake_select/screens.dart';
import 'package:recetas/ui/screen/home/screens.dart';
import 'package:recetas/ui/screen/notification_permission/screens.dart';
import 'package:recetas/ui/screen/order_detail/screens.dart';
import 'package:recetas/ui/screen/order_editor/screens.dart';
import 'package:recetas/ui/screen/orders/screens.dart';
import 'package:recetas/ui/screen/quick_sale/screens.dart';
import 'package:recetas/ui/screen/record_batch/screens.dart';
import 'package:recetas/ui/screen/sales/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

const String _pol = 'prod_polvorones';
const String _longName = 'María de los Ángeles Fernández de la Caridad';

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
  late OrderRepository orders;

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
    orders = getIt<OrderRepository>();
  });

  tearDown(resetDI);

  final now = DateTime.now();
  DateTime day(int offset) =>
      DateTime.utc(now.year, now.month, now.day + offset);

  Future<String> addOrder(
    WidgetTester tester, {
    String name = 'María',
    int units = 10,
    int price = 120,
    int advance = 0,
    int dueIn = 1,
    String? contact,
    String? note,
  }) async => (await tester.runAsync(
    () => orders.saveOrder(
      CustomerOrderDraft(
        customerName: name,
        contact: contact,
        note: note,
        dueDay: day(dueIn),
        dueMinutes: 15 * 60,
        lines: [OrderLine(productId: _pol, units: units, unitPriceCup: price)],
        advanceCup: advance,
      ),
    ),
  ))!;

  Future<CustomerOrder> read(WidgetTester tester, String id) async =>
      (await tester.runAsync(() => orders.getOrder(id)))!;

  Future<int> homeStock(WidgetTester tester) async => (await tester.runAsync(
    () async => (await getIt<CatalogRepository>().getProductsWithHomeStock())
        .firstWhere((p) => p.product.id == _pol)
        .availableAtHome,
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
    Size size = const Size(320, 640),
    bool dark = false,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Quita las pantallas abiertas antes: la clave del navegador las guarda.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(home, dark: dark, textScale: textScale));
    await settle(tester);
  }

  /// Recorre la pantalla entera: un desborde solo salta al dibujarse.
  Future<void> scrollThrough(WidgetTester tester) async {
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(scrollable, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('de Ventas al encargo nuevo con adelanto', (tester) async {
    await show(
      tester,
      const Scaffold(body: SalesView()),
      size: const Size(320, 1600),
    );
    await tap(tester, 'Encargos');
    expect(find.text('Todavía no hay encargos'), findsOneWidget);
    await tap(tester, 'Nuevo encargo');
    expect(find.text('Elige qué te pidió'), findsOneWidget);

    await tap(tester, 'Polvorones');
    expect(find.text('Escribe quién te lo pidió'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'María');
    await tester.pump();
    expect(find.text('Elige para qué día'), findsOneWidget);
    await tap(tester, 'Mañana');
    await tester.tap(find.byIcon(Symbols.add_rounded).first);
    await settle(tester);

    await tap(tester, 'Adelanto, teléfono o nota');
    await tester.tap(
      find.descendant(
        of: find.byType(AppAmountField),
        matching: find.byType(Pressable),
      ),
    );
    await tester.pumpAndSettle();
    for (final digit in ['5', '0']) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tap(tester, 'Listo');
    expect(find.text('Al entregar cobras 150 CUP'), findsOneWidget);
    await tap(tester, 'Guardar encargo');

    expect(find.byType(OrderEditorView), findsNothing);
    expect(find.text('Encargo guardado'), findsOneWidget);
    expect(find.text('María'), findsOneWidget);
    final saved = (await tester.runAsync(orders.getPendingOrders))!.single;
    expect((saved.totalUnits, saved.totalCup, saved.advanceCup), (2, 200, 50));
    expect(saved.dueDay, day(1));
  });

  testWidgets('un adelanto mayor que el total no se puede guardar', (
    tester,
  ) async {
    final id = await addOrder(tester, units: 10, advance: 1000);
    await show(
      tester,
      OrderEditorView(orderId: id),
      size: const Size(320, 1600),
    );
    expect(find.text('Cambiar encargo'), findsOneWidget);
    // Menos unidades: el total baja de lo que ya le dieron.
    await tester.tap(find.byIcon(Symbols.remove_rounded).first);
    await tester.pump();
    await tester.tap(find.byIcon(Symbols.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('El adelanto no puede pasar'), findsOneWidget);
    expect(
      tester
          .widget<AppButton>(find.widgetWithText(AppButton, 'Guardar encargo'))
          .onPressed,
      isNull,
    );

    // Salir con cambios pregunta antes.
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Salir sin guardar?'), findsOneWidget);
    await tap(tester, 'Seguir aquí');
    expect(find.byType(OrderEditorView), findsOneWidget);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('«Otro día» y la hora, letra ×$scale', (tester) async {
      await show(tester, const OrderEditorView(), textScale: scale);
      await tap(tester, 'Polvorones');
      await tester.enterText(find.byType(TextField).first, 'María');
      await tap(tester, 'Otro día');
      expect(tester.takeException(), isNull, reason: 'calendario');
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tap(tester, '15');
      await tap(tester, 'ACEPTAR');
      await tap(tester, 'Poner hora');
      expect(tester.takeException(), isNull, reason: 'reloj');
      await tap(tester, 'ACEPTAR');
      await tap(tester, 'Guardar encargo');

      final saved = (await tester.runAsync(orders.getPendingOrders))!.single;
      expect(saved.dueDay, DateTime.utc(now.year, now.month + 1, 15));
      expect(saved.dueMinutes, 15 * 60);

      await show(tester, OrderEditorView(orderId: saved.id), textScale: scale);
      expect(find.text('Otro día'), findsNothing);
      expect(find.textContaining('15 '), findsWidgets);
      expect(find.text('15:00'), findsOneWidget);
    });
  }

  testWidgets('sugiere clientes de antes con su teléfono', (tester) async {
    await addOrder(tester, contact: '5555 1234');
    await show(tester, const OrderEditorView(), size: const Size(320, 1600));
    await tap(tester, 'María');
    await tap(tester, 'Adelanto, teléfono o nota');
    expect(find.text('5555 1234'), findsOneWidget);
  });

  testWidgets('pide el permiso después de guardar, no antes', (tester) async {
    await tester.runAsync(
      () => getIt<SettingsRepository>().setNotificationPermission(
        AppNotificationPermissionState.unasked,
      ),
    );
    await show(tester, const OrdersView(), size: const Size(320, 1600));
    await tap(tester, 'Nuevo encargo');
    await tap(tester, 'Polvorones');
    await tester.enterText(find.byType(TextField).first, 'Ana');
    await tap(tester, 'Hoy');
    await tap(tester, 'Guardar encargo');
    expect(find.byType(NotificationPermissionView), findsOneWidget);
    expect(find.text('Te recordamos tus encargos'), findsOneWidget);
    expect(
      (await tester.runAsync(orders.getPendingOrders))!.single.customerName,
      'Ana',
    );
    await tap(tester, 'Ahora no');
    expect(find.byType(OrdersView), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('entregar cobra solo lo que falta y se puede deshacer', (
    tester,
  ) async {
    final id = await addOrder(tester, advance: 500);
    await show(
      tester,
      OrderDetailView(orderId: id),
      size: const Size(320, 1200),
    );
    await tap(tester, 'Entregar');
    expect(find.text('¿Entregar a María?'), findsOneWidget);
    await tap(tester, 'Transferencia');
    await tap(tester, 'Entregar y cobrar 700 CUP');
    expect((await read(tester, id)).status, OrderStatus.delivered);
    expect(find.text('Cobraste al entregar'), findsOneWidget);

    await tap(tester, 'Deshacer la entrega');
    await tap(tester, 'Deshacer');
    expect((await read(tester, id)).isPending, isTrue);
    expect(find.text('Entregar'), findsOneWidget);
  });

  testWidgets('si no alcanza dice cuántos faltan y lleva a hornear', (
    tester,
  ) async {
    final stock = await homeStock(tester);
    final id = await addOrder(tester, units: stock + 7);
    Future<void> openShortage() async {
      await show(
        tester,
        OrderDetailView(orderId: id),
        size: const Size(320, 1200),
      );
      expect(find.text('Falta hornear 7'), findsOneWidget);
      await tap(tester, 'Entregar');
      expect(find.text('Faltan 7 de polvorones'), findsOneWidget);
    }

    await openShortage();
    await tap(tester, 'Hornear');
    expect(find.byType(BakeSelectView), findsOneWidget);
    await openShortage();
    await tap(tester, 'Ya lo hice');
    expect(find.byType(RecordBatchView), findsOneWidget);
    expect((await read(tester, id)).isPending, isTrue);
    expect(await homeStock(tester), stock);
  });

  testWidgets('si una tanda en curso lo cubre, lo dice y no pide hornear', (
    tester,
  ) async {
    // 4 panqués en casa y 12 sin revisar.
    final id = (await tester.runAsync(
      () => orders.saveOrder(
        CustomerOrderDraft(
          customerName: 'Ana',
          dueDay: day(1),
          lines: const [
            OrderLine(productId: 'prod_panque', units: 10, unitPriceCup: 180),
          ],
        ),
      ),
    ))!;
    for (final home in <Widget>[
      const OrdersView(),
      OrderDetailView(orderId: id),
    ]) {
      await show(tester, home, size: const Size(320, 1200));
      expect(find.text('En el horno o por revisar: 6'), findsOneWidget);
      expect(find.text('En casa: 4'), findsOneWidget);
      expect(find.textContaining('Falta hornear'), findsNothing);
      expect(find.text('Listo'), findsNothing);
      expect(find.text('Planear lo que falta hornear'), findsNothing);
    }

    // Sigue sin poder entregarlo, y no le propone hacer otra tanda.
    await tap(tester, 'Entregar');
    expect(find.text('Todavía no te alcanza'), findsOneWidget);
    expect(find.text('Faltan 6 de panqué'), findsOneWidget);
    expect(find.textContaining('Cuando salgan, revisa'), findsOneWidget);
    expect(find.text('Hornear'), findsNothing);
    expect((await read(tester, id)).isPending, isTrue);
  });

  testWidgets('cancelar pregunta por el adelanto solo si lo hay', (
    tester,
  ) async {
    final plain = await addOrder(tester, name: 'Ana');
    await show(
      tester,
      OrderDetailView(orderId: plain),
      size: const Size(320, 1200),
    );
    await tap(tester, 'Cancelar encargo');
    expect(find.text('¿Cancelar este encargo?'), findsOneWidget);
    await tap(tester, 'Cancelar encargo');
    expect((await read(tester, plain)).status, OrderStatus.cancelled);

    final paid = await addOrder(tester, advance: 500);
    await show(
      tester,
      OrderDetailView(orderId: paid),
      size: const Size(320, 1200),
    );
    await tap(tester, 'Cancelar encargo');
    expect(
      find.text('¿Le devolviste los 500 CUP del adelanto?'),
      findsOneWidget,
    );
    await tap(tester, 'No, me quedé con ellos');
    final cancelled = await read(tester, paid);
    expect(
      (cancelled.status, cancelled.advanceKept),
      (OrderStatus.cancelled, true),
    );
    expect(
      find.text('Te quedaste con el adelanto de 500 CUP: ya es ganancia.'),
      findsOneWidget,
    );
  });

  testWidgets('el contacto se copia al tocarlo', (tester) async {
    final copied = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add(call.arguments);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final id = await addOrder(tester, contact: '5555 1234');
    await show(tester, OrderDetailView(orderId: id));
    await tap(tester, '5555 1234');
    expect(copied, [
      {'text': '5555 1234'},
    ]);
  });

  testWidgets('un aviso viejo de un encargo que ya no está no falla', (
    tester,
  ) async {
    await show(tester, const OrderDetailView(orderId: 'no_existe'));
    expect(find.text('Este encargo ya no está'), findsOneWidget);
  });

  testWidgets('el aviso de Inicio abre el encargo', (tester) async {
    await addOrder(tester, dueIn: 0);
    await show(
      tester,
      const Scaffold(body: HomeView()),
      size: const Size(400, 2400),
    );
    final alert = find.textContaining('Encargo de María', findRichText: true);
    await tester.tap(alert.first);
    await settle(tester);
    expect(find.byType(OrderDetailView), findsOneWidget);
  });

  testWidgets('la venta de un encargo abre el encargo', (tester) async {
    final id = await addOrder(tester, advance: 500);
    await tester.runAsync(() => orders.deliverOrder(id));
    await show(
      tester,
      const Scaffold(body: SalesView()),
      size: const Size(400, 2400),
    );
    expect(find.text('Adelanto de un encargo'), findsOneWidget);
    await tap(tester, 'Encargo de María');
    expect(find.byType(OrderDetailView), findsOneWidget);
  });

  testWidgets('Vender avisa si toca unidades de un encargo', (tester) async {
    final stock = await homeStock(tester);
    await addOrder(tester, units: stock);
    await show(
      tester,
      const QuickSaleView(initialProductId: _pol),
      size: const Size(360, 900),
    );
    expect(
      find.text('De lo que hay en casa, $stock son para encargos.'),
      findsOneWidget,
    );
    // No bloquea la venta.
    expect(
      tester.widget<AppButton>(find.byType(AppButton).last).onPressed,
      isNotNull,
    );
  });

  testWidgets('sin ventas todavía también se llega a los encargos', (
    tester,
  ) async {
    await tester.runAsync(getIt<LocalDatabaseDt>().clearAllData);
    await show(tester, const Scaffold(body: SalesView()));
    await tap(tester, 'Encargos');
    await tap(tester, 'Nuevo encargo');
    expect(find.text('Primero crea una receta'), findsOneWidget);
  });

  for (final (dark, scale) in [(false, 1.0), (false, 1.6), (true, 1.6)]) {
    testWidgets(
      '320 px, letra ×$scale${dark ? ', oscuro' : ''}: nada se sale',
      (tester) async {
        await addOrder(tester, name: 'Atrasada', dueIn: -3);
        final big = await addOrder(
          tester,
          name: _longName,
          units: 9999,
          price: 98765,
          advance: 9876543,
          contact: 'Calle 23 entre L y M, apartamento 14, 5555 1234',
          note: 'Sin nueces y en dos cajas, que son para un cumpleaños.',
        );
        final delivered = await addOrder(
          tester,
          name: _longName,
          advance: 1200,
        );
        final kept = await addOrder(tester, name: _longName, advance: 1200);
        await tester.runAsync(() async {
          await orders.deliverOrder(delivered);
          await orders.cancelOrder(kept, keepAdvance: true);
        });

        final screens = <String, Widget>{
          'lista': const OrdersView(),
          'nuevo': const OrderEditorView(),
          'cambiar': OrderEditorView(orderId: big),
          'por entregar': OrderDetailView(orderId: big),
          'entregado': OrderDetailView(orderId: delivered),
          'cancelado': OrderDetailView(orderId: kept),
          'ventas': const Scaffold(body: SalesView()),
        };
        for (final MapEntry(:key, :value) in screens.entries) {
          await show(tester, value, dark: dark, textScale: scale);
          await scrollThrough(tester);
          expect(tester.takeException(), isNull, reason: key);
        }

        // Y las hojas.
        final small = await addOrder(tester, name: _longName, advance: 500);
        for (final (id, button) in [
          (small, 'Entregar'),
          (small, 'Cancelar encargo'),
          (big, 'Entregar'),
        ]) {
          await show(
            tester,
            OrderDetailView(orderId: id),
            dark: dark,
            textScale: scale,
          );
          // «Cancelar» queda abajo y la lista solo arma lo que se ve.
          if (button != 'Entregar') await scrollThrough(tester);
          await tap(tester, button);
          expect(find.byType(BottomSheet), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'hoja $button');
        }
      },
    );
  }
}
