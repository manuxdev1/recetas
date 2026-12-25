import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:recetas/core/core.dart';
import 'package:recetas/data/datasource/backup/datasources.dart';
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/datasource/device/datasources.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Archivo real, sin la hoja del sistema ni el selector.
class _TestRecipeFileDt extends RecipeFileImplDt {
  _TestRecipeFileDt({super.tempDir});

  bool shareAccepted = true;
  String? sharedPath;
  String? toPick;

  @override
  Future<bool> shareFile(String path, {Rectangle<double>? origin}) async {
    sharedPath = path;
    return shareAccepted;
  }

  @override
  Future<String?> pickFile() async => toPick;
}

class _Phone {
  _Phone._(this.root, this.db);

  static Future<_Phone> create(Directory parent, String name) async {
    final root = Directory(p.join(parent.path, name));
    for (final dir in ['Documents', 'cache']) {
      await Directory(p.join(root.path, dir)).create(recursive: true);
    }
    final db = LocalDatabaseImplDt(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, 'recetas.db'),
    );
    await db.init();
    addTearDown(db.close);
    final phone = _Phone._(root, db)..use();
    return phone;
  }

  final Directory root;
  final LocalDatabaseImplDt db;

  /// La ruta de Documents es global: hay que decir qué teléfono «está en mano».
  void use() => LocalMediaPath.configure(p.join(root.path, 'Documents'));

  late final files = _TestRecipeFileDt(
    tempDir: () async => Directory(p.join(root.path, 'cache')),
  );
  late final catalogDt = CatalogImplDt(db);
  late final catalog = CatalogRepositoryImpl(
    catalogDt,
    MediaImplDt(
      enabled: false,
      documentsDir: () async => Directory(p.join(root.path, 'Documents')),
    ),
  );
  late final share = RecipeShareRepositoryImpl(files, catalogDt);

  Directory get media =>
      Directory(p.join(root.path, 'Documents', LocalMediaPath.folder));

  List<String> get mediaFiles => media.existsSync()
      ? [for (final f in media.listSync()) p.basename(f.path)]
      : const [];

  List<String> get tempFiles => [
    for (final f in Directory(
      p.join(root.path, 'cache'),
    ).listSync(recursive: true))
      if (f is File) p.basename(f.path),
  ];

  Future<Map<String, List<Map<String, Object?>>>> dump() async {
    final tables = await db.db.query(
      'sqlite_master',
      columns: ['name'],
      where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    return {
      for (final t in tables)
        t['name']! as String: await db.db.query(
          t['name']! as String,
          orderBy: 'rowid',
        ),
    };
  }

  Future<RecipeImportReview> review(ImportedRecipe recipe) async {
    final supplies = await catalog.getAllSupplies();
    return RecipeImportReview(
      ingredients: recipe.ingredients,
      supplies: supplies,
      conversions: await catalog.getConversionsBySupplyIds([
        for (final s in supplies) s.id,
      ]),
    );
  }

  Future<ImportedRecipe> open(String path) async {
    use();
    files.toPick = path;
    return (await share.openRecipe())!;
  }
}

/// JPEG de 16×8, mitad roja y mitad azul, que la cámara marcó como «girado»
/// (EXIF orientación 6): de pie mide 8×16, con el rojo arriba.
const String _sidewaysJpeg =
    '/9j/4QAiRXhpZgAATU0AKgAAAAgAAQESAAMAAAABAAYAAAAAAAD/wAARCAAIABADASIAAhEB'
    'AxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQA'
    'AAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0'
    'NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZ'
    'mqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3'
    '+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQA'
    'AQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygp'
    'KjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaX'
    'mJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3'
    '+Pn6/9sAQwAJCQkJCQkQCQkQFhAQEBYeFhYWFh4mHh4eHh4mLiYmJiYmJi4uLi4uLi4uNzc3'
    'Nzc3QEBAQEBISEhISEhISEhI/9sAQwELDAwSERIfEREfSzMqM0tLS0tLS0tLS0tLS0tLS0tL'
    'S0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tL/90ABAAB/9oADAMBAAIRAxEAPwDk'
    'a5Wuqrla9/gz/l//ANu/+3H0/Fv/AC5/7e/Q/9k=';

Matcher _throwsFile(RecipeFileError error) =>
    throwsA(isA<RecipeFileException>().having((e) => e.error, 'error', error));

/// PNG liso de [width]×[height].
Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xFF8B4513), ui.BlendMode.src);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Map<String, Object?> _recipeJson([Map<String, Object?> changes = const {}]) => {
  'app': 'recetas',
  'kind': 'recipe',
  'formatVersion': 1,
  'name': 'Polvorones',
  'ingredients': [
    {'name': 'Harina', 'quantity': 2, 'unit': 'lb'},
  ],
  'stages': <Object?>[],
  ...changes,
};

Future<String> _writeZip(
  Directory dir,
  Map<String, List<int>> entries, {
  CompressionType compression = CompressionType.none,
}) async {
  final archive = Archive();
  for (final MapEntry(:key, :value) in entries.entries) {
    archive.addFile(ArchiveFile.bytes(key, value)..compression = compression);
  }
  final file = File(p.join(dir.path, 'hecho-a-mano.zip'));
  await file.writeAsBytes(ZipEncoder().encodeBytes(archive));
  return file.path;
}

List<int> _json(Object? value) => utf8.encode(jsonEncode(value));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('recetas_share_test');
  });

  tearDown(() => root.delete(recursive: true));

  Future<String> recipeZip(Map<String, Object?> json) =>
      _writeZip(root, {'receta.json': _json(json)});

  /// Teléfono con una receta propia completa, medida de taza incluida.
  Future<(_Phone, String)> sender({String? photoKey}) async {
    final phone = await _Phone.create(root, 'quien-manda');
    final product = await phone.catalog.saveProduct(
      ProductDraft(
        name: 'Polvorones de Mamá',
        photoKey: photoKey,
        unitName: 'paquete',
        shelfLifeDays: 12,
        defaultPriceCup: 77777,
      ),
    );
    final flour = await phone.catalog.saveSupply(
      const SupplyDraft(
        name: 'Harina',
        buyUnit: 'lb',
        priceCup: 88888,
        conversions: [
          SupplyConversionDraft(recipeUnit: 'taza', unitsPerBuyUnit: 3.8),
          SupplyConversionDraft(recipeUnit: 'cda', unitsPerBuyUnit: 60),
        ],
        minStock: 66666,
      ),
    );
    final version = await phone.catalog.saveRecipeVersion(
      RecipeVersionDraft(
        productId: product.id,
        title: 'Más manteca',
        expectedYield: 48,
        ingredients: [
          DraftVersionIngredient(
            supplyId: flour.id,
            quantity: 7.6,
            unit: 'taza',
          ),
        ],
        stages: const [
          RecipeStage(
            index: 1,
            name: 'Hornear',
            temperatureNote: '180 °C',
            minutes: 25,
          ),
        ],
      ),
    );
    return (phone, version.id);
  }

  group('Compartir', () {
    test('el archivo lleva la receta y nada de cuentas ni ids', () async {
      final (phone, versionId) = await sender();
      expect(await phone.share.shareRecipe(versionId), isTrue);

      final path = phone.files.sharedPath!;
      expect(p.basename(path), 'receta-polvorones-de-mama.zip');
      final zip = ZipDecoder().decodeBytes(await File(path).readAsBytes());
      expect(zip.map((e) => e.name), ['receta.json']);
      final text = utf8.decode(zip.first.readBytes()!);
      expect(jsonDecode(text), {
        'app': 'recetas',
        'kind': 'recipe',
        'formatVersion': 1,
        'name': 'Polvorones de Mamá',
        'title': 'Más manteca',
        'unitName': 'paquete',
        'shelfLifeDays': 12,
        'expectedYield': 48,
        'ingredients': [
          {
            'name': 'Harina',
            'quantity': 7.6,
            'unit': 'taza',
            'buyUnit': 'lb',
            'unitsPerBuyUnit': 3.8,
          },
        ],
        'stages': [
          {'name': 'Hornear', 'temperatureNote': '180 °C', 'minutes': 25},
        ],
      });
      for (final secret in ['77777', '88888', '66666', versionId]) {
        expect(text, isNot(contains(secret)));
      }
    });

    test('si se cierra la hoja no quedan temporales', () async {
      final (phone, versionId) = await sender();
      phone.files.shareAccepted = false;
      expect(await phone.share.shareRecipe(versionId), isFalse);
      expect(phone.tempFiles, isEmpty);
    });

    test('la foto viaja reducida y sin los datos de la cámara', () async {
      final phone = await _Phone.create(root, 'con-foto');
      await phone.media.create(recursive: true);
      // Un trozo «tEXt» dentro del PNG hace de dato oculto de la cámara.
      final plain = await _png(2000, 1000);
      final chunk = BytesBuilder()
        ..add([0, 0, 0, 12])
        ..add(utf8.encode('tEXtGPS\u0000lat=23.1'))
        ..add([0, 0, 0, 0]);
      final photo = File(p.join(phone.media.path, 'photo_1.png'));
      await photo.writeAsBytes([
        ...plain.sublist(0, 33),
        ...chunk.takeBytes(),
        ...plain.sublist(33),
      ]);
      final (_, versionId) = await (() async {
        final product = await phone.catalog.saveProduct(
          ProductDraft(
            name: 'Pan',
            photoKey: photo.path,
            unitName: 'unidad',
            shelfLifeDays: 3,
            defaultPriceCup: 0,
          ),
        );
        final supply = await phone.catalog.saveSupply(
          const SupplyDraft(
            name: 'Harina',
            buyUnit: 'lb',
            priceCup: 1,
            conversions: [],
          ),
        );
        final version = await phone.catalog.saveRecipeVersion(
          RecipeVersionDraft(
            productId: product.id,
            title: 'Normal',
            expectedYield: 1,
            ingredients: [
              DraftVersionIngredient(
                supplyId: supply.id,
                quantity: 1,
                unit: 'lb',
              ),
            ],
            stages: const [],
          ),
        );
        return (product, version.id);
      })();

      await phone.share.shareRecipe(versionId);
      final zip = ZipDecoder().decodeBytes(
        await File(phone.files.sharedPath!).readAsBytes(),
      );
      final sent = zip.find('foto.png')!.readBytes()!;
      expect(latin1.decode(sent), isNot(contains('lat=23.1')));
      final image = (await (await ui.instantiateImageCodec(
        sent,
      )).getNextFrame()).image;
      expect((image.width, image.height), (1024, 512));
    });

    test('una foto tomada de lado llega derecha', () async {
      final phone = await _Phone.create(root, 'recibe');
      final recipe = await phone.open(
        await _writeZip(root, {
          'receta.json': _json(_recipeJson()),
          'foto.png': base64Decode(_sidewaysJpeg),
        }),
      );
      final codec = await ui.instantiateImageCodec(
        await File(recipe.photoPath!).readAsBytes(),
      );
      final image = (await codec.getNextFrame()).image;
      expect((image.width, image.height), (8, 16));
      final pixels = (await image.toByteData())!;
      expect(pixels.getUint8(0), greaterThan(200), reason: 'arriba, rojo');
      expect(pixels.getUint8(8 * 15 * 4), lessThan(60), reason: 'abajo, azul');
    });

    for (final key in ['polvorones', '/no/existe.jpg']) {
      test('sin archivo de foto («$key») se comparte igual', () async {
        final (phone, versionId) = await sender(photoKey: key);
        expect(await phone.share.shareRecipe(versionId), isTrue);
        final recipe = await phone.open(phone.files.sharedPath!);
        expect(recipe.photoPath, isNull);
      });
    }
  });

  group('Abrir', () {
    test('ida y vuelta en otro teléfono vacío', () async {
      final (old, versionId) = await sender();
      await old.share.shareRecipe(versionId);

      final fresh = await _Phone.create(root, 'quien-recibe');
      final recipe = await fresh.open(old.files.sharedPath!);
      expect(recipe.name, 'Polvorones de Mamá');
      expect((await fresh.dump())['products'], isEmpty);

      final review = await fresh.review(recipe)
        ..addAllMissing();
      final newId = await fresh.catalog.saveImportedRecipe(
        review.buildDraft(
          newProduct: ProductDraft(
            name: recipe.name,
            unitName: recipe.unitName!,
            shelfLifeDays: recipe.shelfLifeDays!,
            defaultPriceCup: 0,
          ),
          title: recipe.title!,
          expectedYield: recipe.expectedYield!,
          stages: recipe.stages,
        ),
      );

      final saved = (await fresh.catalog.getVersionFullStats(newId))!;
      expect(saved.product.name, 'Polvorones de Mamá');
      expect(saved.product.unitName, 'paquete');
      expect(saved.product.shelfLifeDays, 12);
      expect(saved.product.defaultPriceCup, 0);
      expect(saved.summary.title, 'Más manteca');
      expect(saved.summary.code, 'v1');
      expect(saved.summary.isBest, isTrue);
      expect(saved.summary.expectedYield, 48);
      expect(saved.stages.single.minutes, 25);
      expect(saved.stages.single.temperatureNote, '180 °C');
      expect(saved.ingredients.single.quantity, 7.6);
      expect(saved.ingredients.single.unit, 'taza');

      final flour = (await fresh.catalog.getAllSupplies()).single;
      expect(flour.lastPriceCup, 0);
      expect(
        (await fresh.catalog.getConversionsBySupplyIds([flour.id]))[flour.id],
        {'taza': 3.8},
      );
      // Lo que faltaba sale en la lista de compras con lo que pide la receta.
      final toBuy = (await fresh.catalog.getShoppingList()).single;
      expect(toBuy.supplyId, flour.id);
      expect(toBuy.minStock, closeTo(2, 1e-9));
    });

    test('la foto llega y se guarda entre las propias', () async {
      final path = await _writeZip(root, {
        'receta.json': _json(_recipeJson()),
        'foto.png': await _png(40, 20),
      });
      final phone = await _Phone.create(root, 'recibe');
      final recipe = await phone.open(path);
      expect(File(recipe.photoPath!).existsSync(), isTrue);

      final review = await phone.review(recipe)
        ..addAllMissing();
      final id = await phone.catalog.saveImportedRecipe(
        review.buildDraft(
          newProduct: const ProductDraft(
            name: 'Polvorones',
            unitName: 'unidad',
            shelfLifeDays: 5,
            defaultPriceCup: 0,
          ),
          photoPath: recipe.photoPath,
          title: 'x',
          expectedYield: 1,
          stages: const [],
        ),
      );
      final key = (await phone.catalog.getVersionFullStats(
        id,
      ))!.product.photoKey!;
      expect(phone.mediaFiles, [p.basename(key)]);
      await phone.share.discard();
      expect(phone.tempFiles, isEmpty);
    });

    test('una unidad que no conoce queda por preguntar', () async {
      final phone = await _Phone.create(root, 'recibe');
      final recipe = await phone.open(
        await recipeZip(
          _recipeJson({
            'ingredients': [
              {'name': 'Sal', 'quantity': 2, 'unit': 'pizca'},
              {'name': 'Canela'},
            ],
          }),
        ),
      );
      final [salt, cinnamon] = recipe.ingredients;
      expect(salt.unit, isNull);
      expect(salt.quantity, 2);
      expect(salt.originalText, '2 pizca Sal');
      expect(cinnamon.quantity, isNull);
      expect(recipe.expectedYield, isNull);
    });

    Future<void> expectRejected(String path, RecipeFileError error) async {
      final phone = await _Phone.create(root, 'recibe');
      final before = await phone.dump();
      await expectLater(phone.open(path), _throwsFile(error));
      expect(await phone.dump(), before);
      expect(phone.mediaFiles, isEmpty);
      expect(phone.tempFiles, isEmpty);
    }

    test('una copia de seguridad tiene su propio aviso', () async {
      final path = await _writeZip(root, {
        'manifest.json': _json({'app': 'recetas', 'formatVersion': 1}),
        'recetas.db': List.filled(2000, 1),
      }, compression: CompressionType.deflate);
      await expectRejected(path, RecipeFileError.backupFile);
    });

    test('una receta de una app más nueva pide actualizar', () async {
      await expectRejected(
        await recipeZip({
          'app': 'recetas',
          'kind': 'recipe',
          'formatVersion': 2,
          'todoDistinto': true,
        }),
        RecipeFileError.newerVersion,
      );
    });

    test('un archivo cualquiera o dañado', () async {
      final junk = File(p.join(root.path, 'foto.jpg'));
      await junk.writeAsBytes(List.generate(900, (i) => i % 256));
      await expectRejected(junk.path, RecipeFileError.invalidFile);

      final good = await recipeZip(_recipeJson());
      final bytes = await File(good).readAsBytes();
      await File(good).writeAsBytes(bytes.sublist(0, bytes.length ~/ 2));
      await expectRejected(good, RecipeFileError.invalidFile);

      // Un byte cambiado dentro del JSON: lo delata el CRC.
      final at = latin1.decode(bytes).indexOf('Polvorones');
      bytes[at] = 'B'.codeUnitAt(0);
      await File(good).writeAsBytes(bytes);
      await expectRejected(good, RecipeFileError.invalidFile);
    });

    test('entradas inesperadas, comprimidas o enormes', () async {
      final json = _json(_recipeJson());
      for (final entries in [
        {
          'receta.json': json,
          '../fuera.txt': [1],
        },
        {
          'receta.json': json,
          'foto.exe': [1],
        },
        {
          'receta.json': _json(_recipeJson({'x': 'a' * 300000})),
        },
        {'nada.txt': json},
      ]) {
        await expectRejected(
          await _writeZip(root, entries),
          RecipeFileError.invalidFile,
        );
      }
      await expectRejected(
        await _writeZip(root, {
          'receta.json': json,
        }, compression: CompressionType.deflate),
        RecipeFileError.invalidFile,
      );
      await expectRejected(
        await _writeZip(root, {
          'receta.json': json,
          'foto.png': List.filled(13 * 1024 * 1024, 0),
        }),
        RecipeFileError.invalidFile,
      );
    });

    test('valores que no pueden ser', () async {
      Map<String, Object?> ingredient(Object? quantity) => {
        'ingredients': [
          {'name': 'Harina', 'quantity': quantity, 'unit': 'lb'},
        ],
      };
      for (final bad in <Map<String, Object?>>[
        {'app': 'otra'},
        {'kind': 'menu'},
        {'name': '  '},
        {'name': 'a' * 500},
        {'name': 5},
        {'expectedYield': 0},
        {'expectedYield': 1000000},
        {'shelfLifeDays': -1},
        {'ingredients': <Object?>[]},
        {'ingredients': 'harina'},
        {
          'ingredients': List.filled(500, {'name': 'Harina'}),
        },
        ingredient(0),
        ingredient(-2),
        ingredient(1e12),
        ingredient('2'),
        {
          'stages': [
            {'name': 'Hornear', 'minutes': -1},
          ],
        },
      ]) {
        await expectRejected(
          await recipeZip(_recipeJson(bad)),
          RecipeFileError.invalidFile,
        );
      }
      // jsonDecode convierte 1e999 en infinito.
      final infinite = jsonEncode(
        _recipeJson(),
      ).replaceFirst('"quantity":2', '"quantity":1e999');
      await expectRejected(
        await _writeZip(root, {'receta.json': utf8.encode(infinite)}),
        RecipeFileError.invalidFile,
      );
    });

    test('una receta elegida en «Recuperar una copia» se reconoce', () async {
      final path = await recipeZip(_recipeJson());
      final phone = await _Phone.create(root, 'recibe');
      SharedPreferences.setMockInitialValues({});
      final backup = BackupImplDt(
        phone.db,
        LocalPreferencesImplDt(await SharedPreferences.getInstance()),
        documentsDir: () async =>
            Directory(p.join(phone.root.path, 'Documents')),
        tempDir: () async => Directory(p.join(phone.root.path, 'cache')),
      );
      await expectLater(
        backup.stageFile(path),
        throwsA(
          isA<BackupException>().having(
            (e) => e.error,
            'error',
            BackupError.recipeFile,
          ),
        ),
      );
    });
  });

  group('Guardar', () {
    test('como otra versión no toca el producto que ya había', () async {
      final (phone, _) = await sender(photoKey: 'polvorones');
      final before = (await phone.dump())['products'];
      final productId = before!.single['id']! as String;
      final recipe = await phone.open(await recipeZip(_recipeJson()));
      final review = await phone.review(recipe);
      expect(review.lines.single.supplyKey, isNotNull);
      final id = await phone.catalog.saveImportedRecipe(
        review.buildDraft(
          productId: productId,
          title: 'La de Ana',
          expectedYield: 30,
          stages: const [],
        ),
      );
      final after = await phone.dump();
      expect(after['products'], before);
      expect(after['supplies'], hasLength(1));
      final saved = (await phone.catalog.getVersionFullStats(id))!;
      expect(saved.summary.code, 'v2');
      expect(saved.summary.isBest, isFalse);
    });

    test('agrega solo la equivalencia que faltaba', () async {
      final (phone, _) = await sender();
      final flour = (await phone.catalog.getAllSupplies()).single;
      final recipe = await phone.open(
        await recipeZip(
          _recipeJson({
            'ingredients': [
              {'name': 'Harina', 'quantity': 250, 'unit': 'ml'},
            ],
          }),
        ),
      );
      final review = await phone.review(recipe);
      expect(review.isReady, isFalse);
      review.setEquivalence(review.lines.single.id, 800);
      await phone.catalog.saveImportedRecipe(
        review.buildDraft(
          newProduct: const ProductDraft(
            name: 'Otro',
            unitName: 'unidad',
            shelfLifeDays: 5,
            defaultPriceCup: 0,
          ),
          title: 'x',
          expectedYield: 1,
          stages: const [],
        ),
      );
      expect(
        (await phone.catalog.getConversionsBySupplyIds([flour.id]))[flour.id],
        {'taza': 3.8, 'cda': 60, 'ml': 800},
      );
      expect((await phone.catalog.getAllSupplies()).single.minStock, 66666);
    });

    test('si falla al final no queda nada, ni la foto', () async {
      final path = await _writeZip(root, {
        'receta.json': _json(
          _recipeJson({
            'stages': [
              {'name': 'Hornear', 'minutes': 20},
            ],
          }),
        ),
        'foto.png': await _png(10, 10),
      });
      final phone = await _Phone.create(root, 'recibe');
      await phone.db.db.execute(
        'CREATE TRIGGER falla BEFORE INSERT ON recipe_stages '
        "BEGIN SELECT RAISE(ABORT, 'sin espacio'); END",
      );
      final before = await phone.dump();
      final recipe = await phone.open(path);
      final review = await phone.review(recipe)
        ..addAllMissing();
      var notified = 0;
      final sub = phone.catalog.watchChanges.listen((_) => notified++);
      addTearDown(sub.cancel);
      await expectLater(
        phone.catalog.saveImportedRecipe(
          review.buildDraft(
            newProduct: const ProductDraft(
              name: 'Polvorones',
              unitName: 'unidad',
              shelfLifeDays: 5,
              defaultPriceCup: 0,
            ),
            photoPath: recipe.photoPath,
            title: 'x',
            expectedYield: 1,
            stages: recipe.stages,
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect(await phone.dump(), before);
      expect(phone.mediaFiles, isEmpty);
      expect(notified, 0);
      // La foto temporal sigue ahí para poder reintentar.
      expect(File(recipe.photoPath!).existsSync(), isTrue);
    });
  });
}
