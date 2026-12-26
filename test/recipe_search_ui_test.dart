import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/screen/recipe_import/screens.dart';
import 'package:recetas/ui/screen/recipe_paste/screens.dart';
import 'package:recetas/ui/screen/recipe_search/screens.dart';
import 'package:recetas/ui/screen/recipes/screens.dart';
import 'package:recetas/ui/screen/version_detail/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

const Size _phone = Size(320, 640);
const String _good = '* 500 g de harina\n* 2 huevos\n* 100 g de azúcar';
const String _vague = '* Harina\n* Huevos\n* Azúcar';

RecipeSearchDto _found(
  Map<String, String> recipes, {
  int? next,
}) => RecipeSearchDto.fromBody(
  jsonEncode({
    if (next != null) 'continue': {'gsroffset': next},
    'query': {
      'pages': [
        for (final (index, entry) in recipes.entries.indexed)
          {
            'title': 'Artes culinarias/Recetas/${entry.key}',
            'index': index,
            'revisions': [
              {
                'slots': {
                  'main': {
                    'content':
                        '{{Artes culinarias/Datos de receta|comensales = 6'
                        '|ingredientes =\n${entry.value}\n|procedimiento =\n'
                        '# Mezclar.\n# Hornear 30 minutos a 180 °C.}}',
                  },
                },
              },
            ],
          },
      ],
    },
  }),
);

/// Internet de mentira: el resto es lo que usa la app.
class _FakeSearchDt implements RecipeSearchDt {
  final List<(String, int)> asked = [];
  int cancels = 0;
  Future<RecipeSearchDto> Function(String term, int offset) answer =
      (_, _) async => _found({'Flan de prueba': _good});

  @override
  Future<RecipeSearchDto> search(String term, {int offset = 0}) {
    asked.add((term, offset));
    return answer(term, offset);
  }

  @override
  void cancel() => cancels++;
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
  late _FakeSearchDt web;
  late CatalogRepository catalog;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    web = _FakeSearchDt();
    getIt.unregister<RecipeSearchRepository>();
    getIt.registerSingleton<RecipeSearchRepository>(
      RecipeSearchRepositoryImpl(web),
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

  /// Con la animación de espera en marcha nunca se queda quieto.
  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 400));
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

  Future<void> type(WidgetTester tester, String term) async {
    await tester.enterText(find.byType(TextField), term);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
  }

  Future<void> stock(
    WidgetTester tester,
    String name,
    String unit,
    double amount,
  ) => tester.runAsync(() async {
    final supply = await catalog.saveSupply(
      SupplyDraft(
        name: name,
        buyUnit: unit,
        priceCup: 100,
        conversions: const [],
      ),
    );
    await catalog.recordStockCount(
      StockCountDraft(
        supplyId: supply.id,
        actualQuantity: amount,
        reason: StockCountReason.countingError,
      ),
    );
  });

  testWidgets('de S40 a buscar, revisar, guardar y volver', (tester) async {
    await show(tester, const Scaffold(body: RecipesView()));
    await tap(tester, 'Traer receta');
    await tester.pumpAndSettle();
    await tap(tester, 'Buscar en internet');
    await settle(tester);
    expect(find.byType(RecipeSearchView), findsOneWidget);

    // No busca con cada letra ni en blanco.
    await tester.enterText(find.byType(TextField), 'fl');
    await tester.pump(const Duration(seconds: 2));
    await type(tester, '   ');
    expect(web.asked, isEmpty);
    await type(tester, 'flan');
    await settle(tester);
    expect(web.asked, [('flan', 0)]);
    expect(find.text('Harina, Huevos, Azúcar'), findsOneWidget);
    // Sin insumos anotados no hay nada que contar.
    expect(find.textContaining('Tienes'), findsNothing);

    await tap(tester, 'Flan de prueba');
    await settle(tester);
    expect(find.byType(RecipeImportView), findsOneWidget);
    // Volver no gasta otra búsqueda.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Flan de prueba'), findsOneWidget);
    expect(web.asked, hasLength(1));

    await tap(tester, 'Flan de prueba');
    await settle(tester);
    await tester.binding.setSurfaceSize(const Size(320, 4000));
    await tester.pumpAndSettle();
    expect(find.textContaining('«6 comensales»'), findsOneWidget);
    expect(find.text('30 min'), findsOneWidget);
    expect(find.text('180 °C'), findsOneWidget);
    expect(find.text('Wikilibros, licencia CC BY-SA'), findsOneWidget);
    await tap(tester, 'Anotar para comprar lo que no tienes');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar receta').last);
    await settle(tester);
    expect(find.byType(VersionDetailView), findsOneWidget);
    expect(find.text('Wikilibros, licencia CC BY-SA'), findsOneWidget);
    expect(
      find.text(
        'Sacada de https://es.wikibooks.org/wiki/Artes_culinarias/Recetas/'
        'Flan_de_prueba',
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(RecipesView), findsOneWidget);
    expect(find.byType(RecipeSearchView, skipOffstage: false), findsNothing);
  });

  testWidgets('dice lo mismo que la revisión y se pone al día', (tester) async {
    await stock(tester, 'Harina', 'kg', 5);
    // Hay azúcar, pero no alcanza.
    await stock(tester, 'Azúcar', 'kg', 0.01);
    await show(tester, const RecipeSearchView());
    await tap(tester, 'Flan');
    await settle(tester);
    expect(web.asked, [('flan', 0)]);
    expect(find.text('Tienes 1 de 3'), findsOneWidget);
    await tap(tester, 'Flan de prueba');
    await settle(tester);
    expect(find.byType(RecipeImportView), findsOneWidget);
    expect(find.text('Tienes 1 de 3'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await stock(tester, 'Huevos', 'u', 12);
    await settle(tester);
    expect(find.text('Tienes 2 de 3'), findsOneWidget);
  });

  testWidgets('la que no dice cantidades se completa a mano con su enlace', (
    tester,
  ) async {
    web.answer = (_, _) async => _found({'Galleta de prueba': _vague});
    await show(tester, const RecipeSearchView());
    await type(tester, 'galletas');
    await settle(tester);
    expect(find.text('No dice bien las cantidades'), findsOneWidget);
    await tap(tester, 'Galleta de prueba');
    await tester.pumpAndSettle();
    expect(find.text('Esta receta no se puede traer así'), findsOneWidget);
    expect(find.byType(RecipeImportView), findsNothing);
    await tap(tester, 'Abrirla');
    await settle(tester);
    expect(find.byType(RecipePasteView), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    await tester.enterText(
      find.byType(TextField),
      field.controller!.text
          .replaceFirst('\nHarina', '\n2 lb de harina')
          .replaceFirst('\nHuevos', '\n3 huevos'),
    );
    await tester.pump();
    await tap(tester, 'Leer receta');
    await settle(tester);
    final view = tester.widget<RecipeImportView>(find.byType(RecipeImportView));
    expect(view.recipe.name, 'Galleta de prueba');
    expect(view.recipe.ingredients.first.quantity, 2);
    expect(view.recipe.sourceUrl, endsWith('/Galleta_de_prueba'));
  });

  testWidgets('«Ver más» sigue la lista sin repetir', (tester) async {
    web.answer = (_, offset) async => offset == 0
        ? _found({'Pan uno': _good}, next: 10)
        : _found({'Pan uno': _good, 'Pan dos': _good});
    await show(tester, const RecipeSearchView());
    await type(tester, 'pan');
    await settle(tester);
    await tap(tester, 'Ver más');
    await settle(tester);
    expect(web.asked, [('pan', 0), ('pan', 10)]);
    expect(find.text('Pan uno'), findsOneWidget);
    expect(find.text('Pan dos'), findsOneWidget);
    expect(find.text('Ver más'), findsNothing);
  });

  testWidgets('si falla «Ver más», lo anterior sigue y se reintenta', (
    tester,
  ) async {
    var fail = true;
    web.answer = (_, offset) async => offset == 0
        ? _found({'Pan uno': _good}, next: 10)
        : fail
        ? throw const RecipeSourceException(RecipeSourceError.offline)
        : _found({'Pan dos': _good});
    await show(tester, const RecipeSearchView());
    await type(tester, 'pan');
    await settle(tester);
    await tap(tester, 'Ver más');
    await settle(tester);
    expect(find.text('Pan uno'), findsOneWidget);
    fail = false;
    await tap(tester, 'Reintentar');
    await settle(tester);
    expect(web.asked.last, ('pan', 10));
    expect(find.text('Pan uno'), findsOneWidget);
    expect(find.text('Pan dos'), findsOneWidget);
  });

  testWidgets('se puede cancelar y lo que llegue después no cuenta', (
    tester,
  ) async {
    final late = Completer<RecipeSearchDto>();
    web.answer = (_, _) => late.future;
    await show(tester, const RecipeSearchView());
    await type(tester, 'flan');
    await wait(tester);
    expect(find.text('Buscando «flan»…'), findsOneWidget);
    await tap(tester, 'Cancelar');
    await wait(tester);
    expect(web.cancels, 1);
    expect(find.text('Prueba con'), findsOneWidget);
    late.complete(_found({'Tarde': _good}));
    await settle(tester);
    expect(find.text('Tarde'), findsNothing);
  });

  testWidgets('la respuesta de una búsqueda vieja no pisa la nueva', (
    tester,
  ) async {
    final old = Completer<RecipeSearchDto>();
    web.answer = (term, _) =>
        term == 'pan' ? old.future : Future.value(_found({'Flan': _good}));
    await show(tester, const RecipeSearchView());
    await type(tester, 'pan');
    await wait(tester);
    await type(tester, 'flan casero');
    await settle(tester);
    old.complete(_found({'Pan viejo': _good}));
    await settle(tester);
    expect(find.text('Flan'), findsOneWidget);
    expect(find.text('Pan viejo'), findsNothing);
  });

  testWidgets('salir mientras busca corta la búsqueda', (tester) async {
    web.answer = (_, _) => Completer<RecipeSearchDto>().future;
    await show(tester, const Scaffold(body: Text('Inicio')));
    unawaited(
      StackedService.navigatorKey!.currentState!.pushNamed(
        Routes.recipeSearchView,
      ),
    );
    await settle(tester);
    await type(tester, 'pan');
    await wait(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Inicio'), findsOneWidget);
    expect(web.cancels, 1);
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.8]) {
      testWidgets('todo cabe en 320 (${dark ? 'oscuro' : 'claro'}, letra '
          '×$scale)', (tester) async {
        await show(
          tester,
          const RecipeSearchView(),
          dark: dark,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        for (final (error, text) in [
          (RecipeSourceError.offline, 'No hay internet'),
          (RecipeSourceError.timeout, 'muy lenta'),
          (RecipeSourceError.busy, 'esperar un momento'),
          (RecipeSourceError.siteFailed, 'no respondió bien'),
        ]) {
          web.answer = (_, _) async => throw RecipeSourceException(error);
          await type(tester, 'pan');
          await settle(tester);
          expect(find.textContaining(text, findRichText: true), findsWidgets);
          expect(tester.takeException(), isNull);
        }
        final retry = tester.getSize(
          find.ancestor(
            of: find.text('Reintentar'),
            matching: find.byType(AppButton),
          ),
        );
        expect(retry.height, greaterThanOrEqualTo(44));

        web.answer = (_, _) async => _found({});
        await type(tester, 'xyz');
        await settle(tester);
        expect(find.text('No hay recetas de «xyz»'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await stock(tester, 'Harina', 'kg', 5);
        web.answer = (_, _) async => _found({
          'Bizcocho de nombre larguísimo con frutas y nueces': _good,
          'Galleta de prueba': _vague,
        }, next: 10);
        await type(tester, 'bizcocho');
        await settle(tester);
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(find.text('Ver más'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tap(tester, 'Galleta de prueba');
        await tester.pumpAndSettle();
        expect(find.text('Abrirla'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
