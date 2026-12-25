import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/app/app.router.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/bake_ingredients/screens.dart';
import 'package:recetas/ui/screen/product_detail/screens.dart';
import 'package:recetas/ui/screen/quick_purchase/screens.dart';
import 'package:recetas/ui/screen/recipe_import/screens.dart';
import 'package:recetas/ui/screen/recipe_ready/screens.dart';
import 'package:recetas/ui/screen/recipes/screens.dart';
import 'package:recetas/ui/screen/record_batch/screens.dart';
import 'package:recetas/ui/screen/shopping_list/screens.dart';
import 'package:recetas/ui/screen/supply_detail/screens.dart';
import 'package:recetas/ui/screen/version_detail/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stacked_services/stacked_services.dart';

class _FakeShareRepository implements RecipeShareRepository {
  RecipeFileError? error;
  ImportedRecipe? toOpen;
  bool accepted = true;
  String? sharedVersionId;
  Rectangle<double>? origin;
  int discarded = 0;

  @override
  Future<bool> shareRecipe(
    String versionId, {
    Rectangle<double>? origin,
  }) async {
    sharedVersionId = versionId;
    this.origin = origin;
    if (error != null) throw RecipeFileException(error!);
    return accepted;
  }

  @override
  Future<ImportedRecipe?> openRecipe() async {
    if (error != null) throw RecipeFileException(error!);
    return toOpen;
  }

  @override
  Future<void> discard() async => discarded++;
}

ImportedIngredient _ing(String name, [double? quantity, String? unit]) =>
    ImportedIngredient(
      name: name,
      quantity: quantity,
      unit: unit,
      originalText: '$name al gusto',
    );

ImportedRecipe _recipe(
  List<ImportedIngredient> ingredients, {
  String name = 'Polvorones',
  int? expectedYield = 48,
}) => ImportedRecipe(
  name: name,
  title: 'Más manteca',
  unitName: 'paquete',
  shelfLifeDays: 9,
  expectedYield: expectedYield,
  ingredients: ingredients,
  stages: const [
    RecipeStage(
      index: 1,
      name: 'Hornear',
      temperatureNote: '180 °C',
      minutes: 25,
    ),
  ],
);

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
  late _FakeShareRepository share;
  late CatalogRepository catalog;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    share = _FakeShareRepository();
    getIt.unregister<RecipeShareRepository>();
    getIt.registerSingleton<RecipeShareRepository>(share);
    catalog = getIt<CatalogRepository>();
  });

  tearDown(resetDI);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<Supply> supply(
    WidgetTester tester,
    String name, {
    String buyUnit = 'lb',
    double stock = 0,
    int price = 100,
  }) async => (await tester.runAsync(() async {
    final saved = await catalog.saveSupply(
      SupplyDraft(
        name: name,
        buyUnit: buyUnit,
        priceCup: price,
        conversions: const [],
      ),
    );
    if (stock > 0) {
      await catalog.recordStockCount(
        StockCountDraft(
          supplyId: saved.id,
          actualQuantity: stock,
          reason: StockCountReason.countingError,
        ),
      );
    }
    return saved;
  }))!;

  Future<void> open(
    WidgetTester tester,
    ImportedRecipe recipe, {
    Size size = const Size(320, 3000),
    bool dark = false,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(const Scaffold(), dark: dark, textScale: textScale),
    );
    // Encima de otra pantalla, como en la app: al guardar sale de la pila.
    unawaited(
      StackedService.navigatorKey!.currentState!.pushNamed(
        Routes.recipeImportView,
        arguments: RecipeImportViewArguments(recipe: recipe),
      ),
    );
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder.last);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, List<String> keys) async {
    final keypad = find.byType(NumericKeypad);
    for (final key in keys) {
      await tester.tap(find.descendant(of: keypad, matching: find.text(key)));
      await tester.pump();
    }
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
  }

  testWidgets('revisa, anota lo que falta, guarda y va a la receta', (
    tester,
  ) async {
    await supply(tester, 'Harina', stock: 9);
    await supply(tester, 'Azúcar', stock: 1);
    await open(
      tester,
      _recipe([
        _ing('Harina de trigo', 2, 'lb'),
        _ing('Azúcar', 3, 'lb'),
        _ing('Canela', 100, 'g'),
        _ing('Miel', 1, 'L'),
      ]),
    );
    expect(find.text('Tienes 1 de 4'), findsOneWidget);
    expect(find.text('Lo tienes'), findsOneWidget);
    expect(find.text('Usa tu insumo: Harina'), findsOneWidget);
    expect(find.text('Tienes poco'), findsOneWidget);
    expect(find.text('Para una tanda necesitas 2 lb más'), findsOneWidget);
    expect(find.text('Te falta'), findsNWidgets(2));
    expect(find.text('Falta decidir 2 ingredientes'), findsOneWidget);

    // Con algo pendiente, guardar no hace nada.
    await tap(tester, 'Guardar receta');
    await settle(tester);
    expect((await tester.runAsync(catalog.getProductsWithHomeStock)), isEmpty);

    await tap(tester, 'Anotar para comprar lo que no tienes');
    expect(find.text('Por comprar'), findsNWidgets(2));
    expect(find.textContaining('Sin precio: Canela, Miel.'), findsOneWidget);

    await tap(tester, 'Guardar receta');
    await settle(tester);
    expect(find.byType(VersionDetailView), findsOneWidget);
    expect(find.byType(RecipeImportView), findsNothing);
    expect(
      find.textContaining('Falta el precio de Canela, Miel'),
      findsOneWidget,
    );
    expect(find.text('Sin precio'), findsNWidgets(2));
    expect(share.discarded, 1);

    final toBuy = (await tester.runAsync(catalog.getShoppingList))!;
    expect(toBuy.map((i) => i.supplyName), unorderedEquals(['Canela', 'Miel']));
    // El mínimo de lo que ya tenía no cambia.
    final supplies = (await tester.runAsync(catalog.getAllSupplies))!;
    expect(supplies.firstWhere((s) => s.name == 'Azúcar').minStock, 0);
    final product = (await tester.runAsync(
      catalog.getProductsWithHomeStock,
    ))!.single.product;
    expect(product.name, 'Polvorones');
    expect(product.unitName, 'paquete');
    expect(product.shelfLifeDays, 9);
  });

  testWidgets('no deja guardar gramos de algo que se compra por litro', (
    tester,
  ) async {
    await supply(tester, 'Aceite', buyUnit: 'L', stock: 1);
    await open(tester, _recipe([_ing('Aceite', 400, 'g')]));
    expect(find.text('Falta una medida'), findsOneWidget);
    expect(find.text('Falta decidir 1 ingrediente'), findsOneWidget);

    await tap(tester, '1 L = ? g');
    expect(find.text('¿Cuántos g trae 1 L?'), findsOneWidget);
    await type(tester, ['9', '0', '0']);
    expect(find.text('1 L = 900 g'), findsOneWidget);
    expect(find.text('Lo tienes'), findsOneWidget);

    await tap(tester, 'Guardar receta');
    await settle(tester);
    final saved = (await tester.runAsync(catalog.getAllSupplies))!.single;
    expect(
      (await tester.runAsync(
        () => catalog.getConversionsBySupplyIds([saved.id]),
      ))![saved.id],
      {'g': 900},
    );
  });

  testWidgets('completa cantidad y unidad que la receta no trae', (
    tester,
  ) async {
    await supply(tester, 'Sal', stock: 9);
    await open(tester, _recipe([_ing('Sal')], expectedYield: null));
    expect(find.text('Falta la cantidad'), findsOneWidget);
    expect(find.text('La receta dice: Sal al gusto'), findsOneWidget);
    expect(
      find.textContaining('La receta no dice cuántos salen'),
      findsOneWidget,
    );

    await tap(tester, '¿Cuánto?');
    await type(tester, ['2']);
    expect(find.text('Falta la unidad'), findsOneWidget);
    await tap(tester, '¿Unidad?');
    await tap(tester, 'cda');
    expect(find.text('Lo tienes'), findsOneWidget);
    expect(find.textContaining('Falta decidir'), findsNothing);
  });

  testWidgets('lo parecido se pregunta y se puede cambiar por otro', (
    tester,
  ) async {
    await supply(tester, 'Harina', stock: 9);
    await supply(tester, 'Maicena', stock: 9);
    await open(tester, _recipe([_ing('Harina de maíz', 1, 'lb')]));
    expect(find.text('¿Cuál es?'), findsOneWidget);
    expect(find.text('Es Harina'), findsOneWidget);
    await tap(tester, 'Ninguno de estos');
    expect(find.text('Te falta'), findsOneWidget);
    await tap(tester, 'Usar otro insumo mío');
    await tap(tester, 'Maicena');
    expect(find.text('Usa tu insumo: Maicena'), findsOneWidget);
    expect(find.text('Lo tienes'), findsOneWidget);
  });

  testWidgets('agrega un insumo nuevo con el nombre puesto y sin precio', (
    tester,
  ) async {
    await open(tester, _recipe([_ing('Canela', 100, 'g')]));
    await tester.tap(find.byIcon(Symbols.more_vert_rounded));
    await tester.pumpAndSettle();
    await tap(tester, 'Agregar como insumo nuevo');
    expect(find.text('Nuevo insumo'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Canela'), findsOneWidget);
    // Lo tiene en casa: no va a la lista.
    await tap(tester, 'Hay que comprarlo');
    await tap(tester, 'Guardar');
    expect(find.text('Insumo nuevo'), findsOneWidget);
    await tap(tester, 'Guardar receta');
    await settle(tester);
    final saved = (await tester.runAsync(catalog.getAllSupplies))!.single;
    expect(saved.name, 'Canela');
    expect(saved.buyUnit, 'kg');
    expect(await tester.runAsync(catalog.getShoppingList), isEmpty);
  });

  testWidgets('quitar un ingrediente se puede deshacer', (tester) async {
    await supply(tester, 'Sal', stock: 9);
    await open(tester, _recipe([_ing('Sal', 1, 'cda')]), size: _phone);
    await tester.ensureVisible(find.byIcon(Symbols.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Symbols.more_vert_rounded));
    await tester.pumpAndSettle();
    await tap(tester, 'Quitar de la receta');
    expect(
      find.text('La receta necesita al menos un ingrediente'),
      findsOneWidget,
    );
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('necesita al menos'), findsNothing);
  });

  group('si ya existe un producto con ese nombre', () {
    Future<Product> prepare(WidgetTester tester) async {
      await supply(tester, 'Sal', stock: 9);
      final product = (await tester.runAsync(
        () => catalog.saveProduct(
          const ProductDraft(
            name: 'Polvorón',
            unitName: 'unidad',
            shelfLifeDays: 5,
            defaultPriceCup: 60,
          ),
        ),
      ))!;
      await open(tester, _recipe([_ing('Sal', 1, 'cda')]));
      expect(find.textContaining('Elige cómo guardarla'), findsOneWidget);
      return product;
    }

    testWidgets('puede entrar como otra versión', (tester) async {
      final product = await prepare(tester);
      await tap(tester, 'Como otra versión de «Polvorón»');
      // La unidad y los días son los del producto.
      expect(find.text('¿Cómo lo vendes?'), findsNothing);
      await tap(tester, 'Guardar receta');
      await settle(tester);
      final products = (await tester.runAsync(
        catalog.getProductsWithHomeStock,
      ))!;
      expect(products.single.product.defaultPriceCup, 60);
      final versions = (await tester.runAsync(
        () => catalog.getVersionsForProduct(product.id),
      ))!;
      expect(versions.single.title, 'Más manteca');
    });

    testWidgets('o como un producto aparte', (tester) async {
      final product = await prepare(tester);
      await tap(tester, 'Como un producto aparte');
      await tap(tester, 'Guardar receta');
      await settle(tester);
      final products = (await tester.runAsync(
        catalog.getProductsWithHomeStock,
      ))!;
      expect(products, hasLength(2));
      expect(
        await tester.runAsync(() => catalog.getVersionsForProduct(product.id)),
        isEmpty,
      );
    });
  });

  testWidgets('todo nuevo y sin precio: ninguna pantalla falla ni lo calla', (
    tester,
  ) async {
    await open(
      tester,
      _recipe([_ing('Canela', 100, 'g'), _ing('Miel', 1, 'L')]),
    );
    await tap(tester, 'Anotar para comprar lo que no tienes');
    await tap(tester, 'Guardar receta');
    await settle(tester);
    final product = (await tester.runAsync(
      catalog.getProductsWithHomeStock,
    ))!.single.product;
    final version = (await tester.runAsync(
      () => catalog.getVersionsForProduct(product.id),
    ))!.single;
    final supplies = (await tester.runAsync(catalog.getAllSupplies))!;
    final honey = supplies.firstWhere((s) => s.name == 'Miel');
    final cinnamon = supplies.firstWhere((s) => s.name == 'Canela');
    final detail = (await tester.runAsync(
      () => catalog.getVersionDetail(version.id),
    ))!;
    final batch = buildBatchDraftFromDetail(detail);

    await tester.binding.setSurfaceSize(const Size(800, 3000));
    Future<void> show(Widget view) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(Scaffold(body: view)));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '${view.runtimeType}');
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(
          text.data ?? text.textSpan?.toPlainText() ?? '',
          isNot(matches(RegExp('NaN|Infinity'))),
        );
      }
    }

    await show(const RecipesView());
    expect(find.text('Sin precio'), findsOneWidget);
    expect(find.textContaining('ganas'), findsNothing);
    await show(ProductDetailView(productId: product.id));
    await show(VersionDetailView(versionId: version.id));
    await show(RecipeReadyView(versionId: version.id));
    expect(
      find.textContaining('Falta el precio de Canela, Miel'),
      findsOneWidget,
    );
    await show(SupplyDetailView(supplyId: honey.id));
    await show(const ShoppingListView());

    // Al hornear el costo queda fijo: hay que decir que falta un precio.
    await show(BakeIngredientsView(draft: batch));
    expect(find.textContaining('Sin precio'), findsNWidgets(2));
    await show(RecordBatchView(draft: batch));
    expect(
      find.textContaining('Falta el precio de Canela, Miel'),
      findsOneWidget,
    );

    // La primera compra no es ni «igual» ni una subida.
    await show(QuickPurchaseView(initialSupplyId: honey.id));
    expect(find.textContaining('antes 0'), findsNothing);
    await tester.runAsync(
      () => catalog.recordSupplyPurchase(
        SupplyPurchaseDraft(
          supplyId: honey.id,
          quantity: 1,
          unit: 'L',
          totalPaidCup: 800,
        ),
      ),
    );
    await tester.runAsync(
      () => catalog.saveSupply(
        SupplyDraft(
          id: cinnamon.id,
          name: 'Canela',
          buyUnit: 'kg',
          priceCup: 2000,
          conversions: const [],
        ),
      ),
    );
    final stats = (await tester.runAsync(
      () => catalog.getVersionFullStats(version.id),
    ))!;
    expect(stats.todayIngredientsCostCup, 1000);
    expect(stats.risenSupplyNames, isEmpty);
    expect(stats.previousUnitCostCup, isNull);
    await show(VersionDetailView(versionId: version.id));
    expect(find.text('Sin precio'), findsNothing);
  });

  testWidgets('salir sin guardar no crea nada', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(body: Text('Inicio'))));
    StackedService.navigatorKey!.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => RecipeImportView(
          recipe: _recipe([_ing('Canela', 1, 'cda'), _ing('Miel', 1, 'cda')]),
        ),
      ),
    );
    await settle(tester);
    await tap(tester, 'Anotar para comprar lo que no tienes');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Inicio'), findsOneWidget);
    expect(await tester.runAsync(catalog.getAllSupplies), isEmpty);
    expect(share.discarded, 1);
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('cabe en 320 (${dark ? 'oscuro' : 'claro'}, letra ×$scale)', (
        tester,
      ) async {
        await supply(tester, 'Harina', stock: 1);
        await supply(tester, 'Harina de maíz tostado bien fina', stock: 1);
        await supply(tester, 'Aceite', buyUnit: 'L', stock: 1);
        await tester.runAsync(
          () => catalog.saveProduct(
            const ProductDraft(
              name: 'Polvorones',
              unitName: 'unidad',
              shelfLifeDays: 5,
              defaultPriceCup: 60,
            ),
          ),
        );
        final recipe = _recipe([
          _ing('Harina', 5, 'lb'),
          _ing(
            'Harina de trigo integral molida en piedra',
            12345.25,
            'paquete',
          ),
          _ing('Aceite', 400, 'g'),
          _ing('Cobertura de chocolate con leche y avellanas', 2, 'botella'),
          _ing('Canela'),
        ]);
        // Alto para que se construya todo; luego un teléfono chico de verdad.
        await open(
          tester,
          recipe,
          size: const Size(320, 6000),
          dark: dark,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await tap(tester, 'Anotar para comprar lo que no tienes');
        expect(tester.takeException(), isNull);
        await tester.binding.setSurfaceSize(_phone);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final save = tester.getRect(find.byType(AppSavingButton));
        expect(save.height, greaterThanOrEqualTo(44));
        expect(save.bottom, lessThanOrEqualTo(_phone.height));
      });
    }
  }

  testWidgets('S40 abre la receta recibida o explica por qué no', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const Scaffold(body: RecipesView())));
    await settle(tester);
    Future<void> openFile() async {
      await tester.tap(find.text('Traer receta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('De un archivo'));
    }

    for (final (error, text) in [
      (RecipeFileError.invalidFile, 'no es una receta de esta app'),
      (RecipeFileError.backupFile, 'es una copia de seguridad'),
      (RecipeFileError.newerVersion, 'versión más nueva'),
      (RecipeFileError.failed, 'No se pudo abrir'),
    ]) {
      share.error = error;
      await openFile();
      await tester.pumpAndSettle();
      expect(find.textContaining(text), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(RecipesView)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
    }
    share.error = null;
    // Cerrar el selector sin elegir no hace nada.
    await openFile();
    await tester.pumpAndSettle();
    expect(find.byType(RecipeImportView), findsNothing);

    share.toOpen = _recipe([_ing('Sal', 1, 'cda')]);
    await openFile();
    await settle(tester);
    expect(find.byType(RecipeImportView), findsOneWidget);
  });

  testWidgets('S42 comparte la versión y avisa si falla', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final salt = await supply(tester, 'Sal');
    final version = (await tester.runAsync(() async {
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
        ),
      );
    }))!;
    await tester.pumpWidget(_app(VersionDetailView(versionId: version.id)));
    await settle(tester);
    share.accepted = false;
    await tap(tester, 'Compartir receta');
    expect(share.sharedVersionId, version.id);
    expect(share.origin!.width, greaterThan(0));
    expect(find.byType(SnackBar), findsNothing);

    share.error = RecipeFileError.failed;
    await tap(tester, 'Compartir receta');
    expect(find.textContaining('No se pudo preparar'), findsOneWidget);
  });
}

const Size _phone = Size(320, 640);
