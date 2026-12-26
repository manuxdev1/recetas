import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/recipe_import/screens.dart';
import 'package:recetas/ui/screen/recipe_paste/screens.dart';
import 'package:recetas/ui/screen/recipes/screens.dart';
import 'package:recetas/ui/screen/version_detail/screens.dart';
import 'package:recetas/ui/screen/version_editor/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

const Size _phone = Size(320, 640);
const String _link = 'https://ejemplo.com/polvorones';
const String _html =
    '<h1>Polvorones</h1><p>Para 4 personas</p><h2>Ingredientes para 4 '
    'personas</h2><ul><li>2 tazas (250 g) de harina</li><li>1 cdta de canela'
    '</li></ul><h2>Preparación</h2><p>Mezclar todo bien.</p>'
    '<p>Hornear 25 minutos a 180 °C.</p>';

/// Internet de mentira: el resto es lo que usa la app.
class _FakeWebDt implements RecipeWebDt {
  RecipeSourceError? error;
  Completer<void>? wait;
  final List<Uri> asked = [];

  @override
  Future<({String html, Uri url})> fetchPage(Uri url) async {
    asked.add(url);
    await wait?.future;
    if (error != null) throw RecipeSourceException(error!);
    return (html: _html, url: url);
  }
}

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
  late _FakeWebDt web;
  late CatalogRepository catalog;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    web = _FakeWebDt();
    getIt.unregister<RecipeSourceRepository>();
    getIt.registerSingleton<RecipeSourceRepository>(
      RecipeSourceRepositoryImpl(web),
    );
    catalog = getIt<CatalogRepository>();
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

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Size size = _phone,
    bool dark = false,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(home, dark: dark, textScale: textScale));
    await settle(tester);
  }

  /// Lo que se lee y se escribe en el portapapeles.
  List<MethodCall> mockClipboard(WidgetTester tester, String? text) {
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      // El campo pregunta solo si hay algo (`hasStrings`), sin leerlo.
      if (const {
        'Clipboard.getData',
        'Clipboard.setData',
      }.contains(call.method)) {
        calls.add(call);
      }
      return call.method == 'Clipboard.getData' && text != null
          ? {'text': text}
          : null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  testWidgets('de S40 al enlace, la revisión, guardar y volver', (
    tester,
  ) async {
    final clipboard = mockClipboard(tester, _link);
    await show(tester, const Scaffold(body: RecipesView()));
    await tap(tester, 'Traer receta');
    await tester.pumpAndSettle();
    expect(find.text('De un archivo'), findsOneWidget);
    await tap(tester, 'De una página o un texto');
    await settle(tester);
    expect(find.byType(RecipePasteView), findsOneWidget);
    expect(clipboard, isEmpty, reason: 'solo se lee al tocar «Pegar»');

    // Sin nada escrito no hace nada.
    await tap(tester, 'Leer receta');
    await settle(tester);
    expect(web.asked, isEmpty);

    await tap(tester, 'Pegar lo copiado');
    await tester.pumpAndSettle();
    expect(find.text(_link), findsOneWidget);
    await tap(tester, 'Leer receta');
    await settle(tester);
    expect(web.asked, [Uri.parse(_link)]);
    expect(find.byType(RecipeImportView), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(320, 4000));
    await tester.pumpAndSettle();
    expect(
      find.text('La receta dice: 2 tazas (250 g) de harina'),
      findsOneWidget,
    );
    expect(find.text('La receta dice: 1 cdta de canela'), findsOneWidget);
    expect(find.textContaining('4 personas'), findsOneWidget);
    expect(find.textContaining('Mezclar todo bien.'), findsNothing);
    await tap(tester, 'Ver cómo se hace');
    await tester.pumpAndSettle();
    expect(find.textContaining('Mezclar todo bien.'), findsOneWidget);
    await tap(tester, 'Sacada de $_link');
    await tester.pumpAndSettle();
    expect((clipboard.last.arguments as Map)['text'], _link);
    expect(find.text('Enlace copiado'), findsOneWidget);
    // El aviso se va solo; mientras, tapa el botón de guardar.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tap(tester, 'Anotar para comprar lo que no tienes');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar receta').last);
    await settle(tester);
    expect(find.byType(VersionDetailView), findsOneWidget);
    expect(find.text('Cómo se hace'), findsOneWidget);
    expect(find.textContaining('Hornear 25 minutos'), findsOneWidget);
    expect(find.text('Sacada de $_link'), findsOneWidget);

    // Volver no pasa otra vez por la revisión ni por lo pegado.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(RecipesView), findsOneWidget);
    expect(find.byType(RecipePasteView, skipOffstage: false), findsNothing);
    expect(find.byType(RecipeImportView, skipOffstage: false), findsNothing);
  });

  for (final source in ['', 'Así se preparan\n']) {
    testWidgets(
      'se guarda con el nombre que escribe (traía «${source.trim()}»)',
      (tester) async {
        await show(
          tester,
          const RecipePasteView(),
          size: const Size(320, 3000),
        );
        await tester.enterText(
          find.byType(TextField),
          '${source}Ingredientes:\n1 lb de harina\n1 lb de manteca\nPreparación:\nAmasar.',
        );
        await tester.pump();
        await tap(tester, 'Leer receta');
        await settle(tester);
        expect(web.asked, isEmpty);
        await tap(tester, 'Anotar para comprar lo que no tienes');
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Pan');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar receta').last);
        await settle(tester);
        final book = (await tester.runAsync(catalog.getProductsWithHomeStock))!;
        expect(book.single.product.name, 'Pan');
        final view = tester.widget<VersionDetailView>(
          find.byType(VersionDetailView),
        );
        final stats = await tester.runAsync(
          () => catalog.getVersionFullStats(view.versionId),
        );
        expect(stats!.summary.title, 'Pan');
        expect(stats.summary.preparationNotes, 'Amasar.');
      },
    );
  }

  testWidgets('un texto que no es receta lo dice y no se pierde', (
    tester,
  ) async {
    await show(tester, const RecipePasteView());
    await tester.enterText(find.byType(TextField), 'Hola, ¿cómo estás?');
    await tester.pump();
    await tap(tester, 'Leer receta');
    await settle(tester);
    expect(find.textContaining('Pon cada uno en un renglón'), findsOneWidget);
    // Lo escrito sigue ahí, y al corregirlo se quita el aviso.
    expect(find.text('Hola, ¿cómo estás?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Otra cosa');
    await tester.pump();
    expect(find.byType(AlertCard), findsNothing);
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('cada fallo se explica y cabe en 320 '
          '(${dark ? 'oscuro' : 'claro'}, letra ×$scale)', (tester) async {
        await show(
          tester,
          const RecipePasteView(),
          dark: dark,
          textScale: scale,
        );
        await tester.enterText(find.byType(TextField), _link);
        await tester.pump();
        for (final (error, text) in [
          (RecipeSourceError.offline, 'Revisa que tengas internet'),
          (RecipeSourceError.timeout, 'tardó demasiado'),
          (RecipeSourceError.notFound, 'ya no existe'),
          (RecipeSourceError.siteFailed, 'copia el texto y pégalo aquí'),
          (RecipeSourceError.notAPage, 'una foto, un video'),
          (RecipeSourceError.busy, 'esperar un momento'),
          (RecipeSourceError.noRecipeInPage, 'copia los ingredientes'),
          (RecipeSourceError.failed, 'Algo salió mal'),
        ]) {
          web.error = error;
          await tester.tap(find.text('Leer receta'));
          await settle(tester);
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, 900));
          await tester.pumpAndSettle();
          expect(find.textContaining(text, findRichText: true), findsWidgets);
          expect(find.byType(RecipeImportView), findsNothing);
        }
        // Cada intento leyó lo mismo: el texto no se pierde con el fallo.
        expect(web.asked, List.filled(8, Uri.parse(_link)));
        final button = tester.getRect(find.byType(AppSavingButton));
        expect(button.height, greaterThanOrEqualTo(44));
        expect(button.bottom, lessThanOrEqualTo(_phone.height));
      });
    }
  }

  testWidgets('al pegar otra cosa sobre una receta traída sigue su enlace', (
    tester,
  ) async {
    mockClipboard(tester, 'Pan\n1 lb de harina\n2 huevos');
    await show(tester, const RecipePasteView(initialText: 'Pan\n\n$_link'));
    await tap(tester, 'Pegar lo copiado');
    await tester.pumpAndSettle();
    await tap(tester, 'Leer receta');
    await settle(tester);
    final view = tester.widget<RecipeImportView>(find.byType(RecipeImportView));
    expect(view.recipe.ingredients, hasLength(2));
    expect(view.recipe.sourceUrl, _link);
    expect(web.asked, isEmpty);
  });

  testWidgets('un enlace pegado sobre una receta traída se lee solo', (
    tester,
  ) async {
    const other = 'https://es.m.wikibooks.org/wiki/Otra';
    mockClipboard(tester, other);
    await show(tester, const RecipePasteView(initialText: 'Pan\n\n$_link'));
    await tap(tester, 'Pegar lo copiado');
    await tester.pumpAndSettle();
    await tap(tester, 'Leer receta');
    await settle(tester);
    expect(web.asked, [Uri.parse(other)]);
  });

  testWidgets('sin nada copiado lo dice', (tester) async {
    mockClipboard(tester, null);
    await show(tester, const RecipePasteView());
    await tap(tester, 'Pegar lo copiado');
    await tester.pumpAndSettle();
    expect(find.text('No hay ningún texto copiado.'), findsOneWidget);
  });

  testWidgets('si sale mientras carga, no abre la revisión', (tester) async {
    web.wait = Completer<void>();
    await show(tester, const Scaffold(body: Text('Inicio')));
    unawaited(
      StackedService.navigatorKey!.currentState!.pushNamed(
        Routes.recipePasteView,
      ),
    );
    await settle(tester);
    await tester.enterText(find.byType(TextField), _link);
    await tester.pump();
    await tester.tap(find.text('Leer receta'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.binding.handlePopRoute();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    web.wait!.complete();
    await settle(tester);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.byType(RecipeImportView), findsNothing);
  });

  testWidgets('S43 cambia cómo se hace y no pierde el enlace', (tester) async {
    final version = (await tester.runAsync(() async {
      final salt = await catalog.saveSupply(
        const SupplyDraft(
          name: 'Sal',
          buyUnit: 'lb',
          priceCup: 10,
          conversions: [],
        ),
      );
      final product = await catalog.saveProduct(
        const ProductDraft(
          name: 'Pan',
          unitName: 'unidad',
          shelfLifeDays: 5,
          defaultPriceCup: 60,
        ),
      );
      return catalog.saveRecipeVersion(
        RecipeVersionDraft(
          productId: product.id,
          title: 'Normal',
          expectedYield: 10,
          ingredients: [
            DraftVersionIngredient(supplyId: salt.id, quantity: 1, unit: 'lb'),
          ],
          stages: const [],
          preparationNotes: 'Amasar.',
          sourceUrl: _link,
        ),
      );
    }))!;
    await show(
      tester,
      VersionEditorView(
        productId: version.productId,
        baseVersionId: version.id,
      ),
      size: const Size(600, 800),
    );
    final field = find.widgetWithText(TextField, 'Amasar.');
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(field, 'Amasar.\nReposar.');
    await tester.pump();
    // Sale de la vista y vuelve: el campo se desmonta.
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Amasar.\nReposar.'), findsOneWidget);
    await tester.tap(find.text('Guardar receta').last);
    await settle(tester);
    final saved = (await tester.runAsync(
      () => catalog.getVersionFullStats(version.id),
    ))!;
    expect(saved.summary.preparationNotes, 'Amasar.\nReposar.');
    expect(saved.summary.sourceUrl, _link);
  });

  testWidgets('S43 en 320 con letra grande y costos altos no se sale', (
    tester,
  ) async {
    final version = (await tester.runAsync(() async {
      final nuts = await catalog.saveSupply(
        const SupplyDraft(
          name: 'Almendras',
          buyUnit: 'lb',
          priceCup: 987654,
          conversions: [],
        ),
      );
      final product = await catalog.saveProduct(
        const ProductDraft(
          name: 'Turrón',
          unitName: 'unidad',
          shelfLifeDays: 5,
          defaultPriceCup: 60,
        ),
      );
      return catalog.saveRecipeVersion(
        RecipeVersionDraft(
          productId: product.id,
          title: 'Normal',
          expectedYield: 2,
          ingredients: [
            DraftVersionIngredient(supplyId: nuts.id, quantity: 8, unit: 'lb'),
          ],
          stages: const [],
        ),
      );
    }))!;
    for (final scale in [1.0, 1.6]) {
      await show(
        tester,
        VersionEditorView(
          key: ValueKey(scale),
          productId: version.productId,
          baseVersionId: version.id,
        ),
        textScale: scale,
      );
      expect(tester.takeException(), isNull, reason: 'letra ×$scale');
      expect(find.textContaining('3.950.721 CUP c/u'), findsOneWidget);
      expect(find.textContaining('7.901.442'), findsOneWidget);
    }
  });
}
