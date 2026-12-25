import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/datasource/device/datasources.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _notes = '1. Mezcla la harina.\n2. Hornea 25 minutos a 180 °C.';
const String _url = 'https://ejemplo.com/polvorones';

/// Archivo real, sin la hoja del sistema ni el selector.
class _TestRecipeFileDt extends RecipeFileImplDt {
  _TestRecipeFileDt({super.tempDir});

  String? path;

  @override
  Future<bool> shareFile(String path, {Rectangle<double>? origin}) async {
    this.path = path;
    return true;
  }

  @override
  Future<String?> pickFile() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late LocalDatabaseImplDt db;
  late CatalogImplDt dt;
  late CatalogRepositoryImpl catalog;

  setUpAll(sqfliteFfiInit);

  LocalDatabaseImplDt open(String name) => LocalDatabaseImplDt(
    databaseFactory: databaseFactoryFfi,
    databasePath: p.join(root.path, name),
  );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('recetas_notes_test');
    db = open('recetas.db');
    await db.init();
    dt = CatalogImplDt(db);
    catalog = CatalogRepositoryImpl(dt, MediaImplDt(enabled: false));
  });

  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  Future<RecipeVersionSummary> save({
    String? base,
    String productId = '',
    String supplyId = '',
    String? notes = _notes,
    String? url = _url,
  }) => catalog.saveRecipeVersion(
    RecipeVersionDraft(
      baseVersionId: base,
      productId: productId,
      title: 'Normal',
      expectedYield: 20,
      ingredients: [
        DraftVersionIngredient(supplyId: supplyId, quantity: 1, unit: 'lb'),
      ],
      stages: const [],
      preparationNotes: notes,
      sourceUrl: url,
    ),
  );

  Future<(String, String)> seed() async {
    final product = await catalog.saveProduct(
      const ProductDraft(
        name: 'Polvorones',
        unitName: 'unidad',
        shelfLifeDays: 5,
        defaultPriceCup: 0,
      ),
    );
    final supply = await catalog.saveSupply(
      const SupplyDraft(
        name: 'Harina',
        buyUnit: 'lb',
        priceCup: 1,
        conversions: [],
      ),
    );
    return (product.id, supply.id);
  }

  test('clean conserva los renglones, quita basura y recorta', () {
    expect(PreparationNotes.clean(null), isNull);
    expect(PreparationNotes.clean(' \n\t '), isNull);
    expect(
      PreparationNotes.clean('  Uno \r\n\r\n\r\n\r\nDos\u0000\u200b  tres '),
      'Uno\n\nDos tres',
    );
    // Impar: el tope cae en medio de un emoji, que no se parte.
    final long = PreparationNotes.clean('a${'🍞' * 9000}')!;
    expect(long.length, PreparationNotes.maxLength - 1);
    expect(long, 'a${'🍞' * ((PreparationNotes.maxLength - 2) ~/ 2)}');
  });

  test('se guarda, se edita en el sitio y se puede borrar', () async {
    final (productId, supplyId) = await seed();
    final saved = await save(productId: productId, supplyId: supplyId);
    expect(saved.preparationNotes, _notes);
    expect(saved.sourceUrl, _url);
    final detail = (await catalog.getVersionDetail(saved.id))!;
    expect(detail.summary.preparationNotes, _notes);
    final stats = (await catalog.getVersionFullStats(saved.id))!;
    expect(stats.summary.preparationNotes, _notes);
    expect(stats.summary.sourceUrl, _url);

    final edited = await save(
      base: saved.id,
      productId: productId,
      supplyId: supplyId,
      notes: 'Otra forma',
    );
    expect(edited.id, saved.id);
    expect(edited.preparationNotes, 'Otra forma');
    expect(edited.sourceUrl, _url);
    final cleared = await save(
      base: saved.id,
      productId: productId,
      supplyId: supplyId,
      notes: '  ',
    );
    expect(cleared.preparationNotes, isNull);
  });

  test('clonar una versión se lleva cómo se hace y el enlace', () async {
    final (productId, supplyId) = await seed();
    final saved = await save(productId: productId, supplyId: supplyId);
    final clone = await catalog.cloneVersionWithNote(
      baseVersionId: saved.id,
      changeNote: 'Más manteca',
    );
    expect(clone.id, isNot(saved.id));
    expect(clone.preparationNotes, _notes);
    expect(clone.sourceUrl, _url);
  });

  test('viaja en el archivo compartido', () async {
    final (productId, supplyId) = await seed();
    final long = List.filled(3000, 'Batir. 🍞').join('\n');
    final files = _TestRecipeFileDt(tempDir: () async => root);
    final share = RecipeShareRepositoryImpl(files, dt);
    for (final notes in [_notes, long]) {
      final saved = await save(
        productId: productId,
        supplyId: supplyId,
        notes: notes,
      );
      await share.shareRecipe(saved.id);
      final opened = (await share.openRecipe())!;
      expect(opened.preparationNotes, PreparationNotes.clean(notes));
      expect(opened.sourceUrl, _url);
    }
  });

  test('un archivo sin esos datos, o con un enlace raro, se abre', () {
    Map<String, Object?> json([Map<String, Object?> extra = const {}]) => {
      'app': 'recetas',
      'kind': 'recipe',
      'formatVersion': 1,
      'name': 'Pan',
      'ingredients': [
        {'name': 'Harina'},
      ],
      ...extra,
    };
    final plain = RecipeFileDto.fromJson(json()).toDomain();
    expect(plain.preparationNotes, isNull);
    expect(plain.sourceUrl, isNull);
    for (final url in ['javascript:alert(1)', 'file:///etc/hosts', '', 'x']) {
      final recipe = RecipeFileDto.fromJson(json({'sourceUrl': url}));
      expect(recipe.toDomain().sourceUrl, isNull, reason: url);
    }
    expect(
      () => RecipeFileDto.fromJson(json({'preparation': 'x' * 8001})),
      throwsFormatException,
    );
  });

  test('de la versión 6 a la 7 no se pierde nada', () async {
    final (productId, supplyId) = await seed();
    final saved = await save(productId: productId, supplyId: supplyId);
    for (final column in ['preparation_notes', 'source_url']) {
      await db.db.execute('ALTER TABLE recipe_versions DROP COLUMN $column');
    }
    await db.db.setVersion(6);
    final before = {
      for (final table in ['products', 'supplies', 'recipe_ingredients'])
        table: await db.db.query(table),
    };
    await db.close();

    await db.init();
    expect(await db.db.getVersion(), 7);
    for (final MapEntry(:key, :value) in before.entries) {
      expect(await db.db.query(key), value);
    }
    final migrated = (await catalog.getVersionFullStats(saved.id))!;
    expect(migrated.summary.title, 'Normal');
    expect(migrated.summary.expectedYield, 20);
    expect(migrated.summary.preparationNotes, isNull);
    expect(migrated.summary.sourceUrl, isNull);
  });
}
