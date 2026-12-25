import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:recetas/core/core.dart';
import 'package:recetas/data/datasource/backup/datasources.dart';
import 'package:recetas/data/datasource/device/datasources.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/datasource/onboarding/datasources.dart';
import 'package:recetas/data/datasource/settings/datasources.dart';
import 'package:recetas/data/model/onboarding/models.dart';
import 'package:recetas/data/repository/backup/repositories.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Backup real sin los plugins nativos de compartir y elegir archivo.
class _TestBackupDt extends BackupImplDt {
  _TestBackupDt(
    super.database,
    super.prefs, {
    super.documentsDir,
    super.tempDir,
  });

  bool shareAccepted = true;

  @override
  Future<bool> shareFile(String path, {Rectangle<double>? origin}) async =>
      shareAccepted;
}

class _SpyNotificationsDt extends NotificationsImplDt {
  _SpyNotificationsDt() : super(enabled: false);

  int cancelAllCalls = 0;

  @override
  Future<void> cancelAll() async => cancelAllCalls++;
}

/// Un teléfono simulado: carpetas propias, base en archivo real y preferencias.
class _Phone {
  _Phone._(this.root, this.db, this.prefs, this.backupDt, this.notifications);

  static Future<_Phone> create(
    Directory parent,
    String name, {
    Map<String, Object> prefs = const {},
  }) async {
    final root = Directory(p.join(parent.path, name));
    for (final dir in ['Documents', 'cache', 'databases']) {
      await Directory(p.join(root.path, dir)).create(recursive: true);
    }
    SharedPreferences.setMockInitialValues(prefs);
    final local = LocalPreferencesImplDt(await SharedPreferences.getInstance());
    final db = LocalDatabaseImplDt(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(root.path, 'databases', 'recetas.db'),
    );
    await db.init();
    addTearDown(db.close);
    LocalMediaPath.configure(p.join(root.path, 'Documents'));
    final backupDt = _TestBackupDt(
      db,
      local,
      documentsDir: () async => Directory(p.join(root.path, 'Documents')),
      tempDir: () async => Directory(p.join(root.path, 'cache')),
    );
    return _Phone._(root, db, local, backupDt, _SpyNotificationsDt());
  }

  final Directory root;
  final LocalDatabaseImplDt db;
  final LocalPreferencesImplDt prefs;
  final _TestBackupDt backupDt;
  final _SpyNotificationsDt notifications;

  late final settingsDt = SettingsImplDt(prefs);
  late final onboardingDt = OnboardingImplDt(prefs, db);
  late final repo = BackupRepositoryImpl(
    backupDt,
    settingsDt,
    onboardingDt,
    notifications,
  );

  String get dbPath => p.join(root.path, 'databases', 'recetas.db');
  Directory get media =>
      Directory(p.join(root.path, 'Documents', LocalMediaPath.folder));
  Directory get cache => Directory(p.join(root.path, 'cache'));

  Future<File> addMedia(String name, List<int> bytes) async {
    await media.create(recursive: true);
    return File(p.join(media.path, name)).writeAsBytes(bytes);
  }

  Future<void> addProduct(String id, String name) => db.db.insert('products', {
    'id': id,
    'name': name,
    'unit_name': 'u',
    'shelf_life_days': 5,
    'default_price_cup': 100,
  });

  /// La base como era antes de la versión 11.
  Future<void> dropPurchasePlace() =>
      db.db.execute('ALTER TABLE supply_purchases DROP COLUMN purchase_place');

  /// La base como era antes de la versión 10.
  Future<void> dropWorkTime() async {
    await dropPurchasePlace();
    for (final table in ['recipe_versions', 'batches']) {
      await db.db.execute('ALTER TABLE $table DROP COLUMN work_minutes');
    }
  }

  /// La base como era antes de la versión 9.
  Future<void> dropPlan() async {
    await dropWorkTime();
    await db.db.execute('DROP TABLE bake_plan_items');
  }

  /// La base como era antes de la versión 8.
  Future<void> dropOrders() async {
    await dropPlan();
    await db.db.execute('DROP TABLE order_lines');
    await db.db.execute('DROP TABLE orders');
  }

  Future<List<String>> productNames() async => [
    for (final row in await db.db.query('products', orderBy: 'id'))
      row['name']! as String,
  ];

  /// Todas las filas de todas las tablas.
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

  /// Archivos de una recuperación que no deben quedar al terminar.
  List<String> leftovers() => [
    for (final e in root.listSync(recursive: true))
      if (e.path.endsWith('.incoming') || e.path.endsWith('.pre_restore'))
        p.basename(e.path),
  ];

  /// Datos propios que deben sobrevivir a cualquier fallo.
  Future<void> seedOwnData() async {
    await addProduct('mine', 'Pan propio');
    await addMedia('photo_mine.jpg', [9, 9, 9]);
  }

  Future<void> expectOwnDataIntact() async {
    expect(await productNames(), ['Pan propio']);
    expect(media.listSync().map((e) => p.basename(e.path)), ['photo_mine.jpg']);
    expect(await File(p.join(media.path, 'photo_mine.jpg')).readAsBytes(), [
      9,
      9,
      9,
    ]);
    expect(leftovers(), isEmpty);
  }
}

/// Lo que queda de una copia anterior a la versión 11: igual, sin el sitio de
/// cada compra.
Map<String, List<Map<String, Object?>>> _withoutPurchasePlace(
  Map<String, List<Map<String, Object?>>> dump,
) => {
  ...dump,
  'supply_purchases': [
    for (final row in dump['supply_purchases']!)
      {...row, 'purchase_place': null},
  ],
};

/// Lo que queda de una copia anterior a la versión 10: igual, sin tiempo anotado.
Map<String, List<Map<String, Object?>>> _withoutWorkTime(
  Map<String, List<Map<String, Object?>>> dump,
) => {
  ..._withoutPurchasePlace(dump),
  for (final table in ['recipe_versions', 'batches'])
    table: [
      for (final row in dump[table]!) {...row, 'work_minutes': null},
    ],
};

Matcher _throwsBackup(BackupError error) =>
    throwsA(isA<BackupException>().having((e) => e.error, 'error', error));

Map<String, Object?> _manifest({int schema = 11, int format = 1}) => {
  'app': 'recetas',
  'formatVersion': format,
  'schemaVersion': schema,
  'createdAt': '2026-12-01T10:00:00.000Z',
  'settings': <String, Object?>{},
};

Future<String> _writeZip(Directory dir, Map<String, List<int>> entries) async {
  final archive = Archive();
  for (final MapEntry(:key, :value) in entries.entries) {
    archive.addFile(ArchiveFile.bytes(key, value));
  }
  final file = File(p.join(dir.path, 'hecho-a-mano.zip'));
  await file.writeAsBytes(ZipEncoder().encodeBytes(archive));
  return file.path;
}

List<int> _json(Map<String, Object?> value) => utf8.encode(jsonEncode(value));

void main() {
  late Directory root;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('recetas_backup_test');
  });

  tearDown(() => root.delete(recursive: true));

  /// Base SQLite sana con el `user_version` y las sentencias indicadas.
  Future<List<int>> sqliteBytes({
    required int version,
    List<String> statements = const [],
  }) async {
    final path = p.join(root.path, 'suelta_$version.db');
    final database = await databaseFactoryFfi.openDatabase(path);
    for (final sql in statements) {
      await database.execute(sql);
    }
    await database.setVersion(version);
    await database.close();
    return File(path).readAsBytes();
  }

  Future<List<int>> validDbBytes(String productName) async {
    final phone = await _Phone.create(root, 'origen_$productName');
    await phone.addProduct('other', productName);
    await phone.db.close();
    return File(phone.dbPath).readAsBytes();
  }

  test('ida y vuelta: copia, teléfono nuevo y recuperar todo', () async {
    final old = await _Phone.create(
      root,
      'viejo',
      prefs: {
        SettingsDt.themeModeKey: 'dark',
        SettingsDt.localeKey: 'en',
        SettingsDt.defaultExtrasKey: 'gas,power',
        SettingsDt.hapticsEnabledKey: false,
        SettingsDt.hourlyValueKey: 500,
        SettingsDt.notificationPermKey: 'granted',
      },
    );
    await SampleDataSeeder.seed(old.db);
    await old.db.db.update('batches', {'work_minutes': 180});
    await old.db.db.update('recipe_versions', {'work_minutes': 90});
    final photo = await old.addMedia(
      'photo_1.jpg',
      List.generate(5000, (i) => i % 251),
    );
    final voice = await old.addMedia('voice_1.m4a', [1, 2, 3, 4]);
    await old.db.db.update('products', {'photo_key': photo.path});
    await old.db.db.update('quality_checks', {
      'photo_path': photo.path,
      'voice_note_path': voice.path,
    });
    final before = await old.dump();
    expect(before['quality_checks'], isNotEmpty);

    final zip = await old.repo.createBackup();
    expect(
      p.basename(zip),
      matches(RegExp(r'^recetas-copia-\d{4}-\d{2}-\d{2}\.zip$')),
    );
    // La base sigue abierta y usable tras copiar.
    expect(await old.dump(), before);
    final kept = await File(zip).copy(p.join(root.path, 'guardada.zip'));
    await old.db.close();
    await old.root.delete(recursive: true);

    final fresh = await _Phone.create(
      root,
      'nuevo',
      prefs: {SettingsDt.notificationPermKey: 'denied'},
    );
    final info = await fresh.repo.checkBackup(kept.path);
    expect(DateTime.now().difference(info.createdAt).inMinutes, 0);
    expect(await fresh.productNames(), isEmpty, reason: 'revisar no toca nada');
    await fresh.repo.restoreCheckedBackup();

    expect(await fresh.dump(), before);
    final qc = (await fresh.db.db.query('quality_checks')).first;
    final photoNow = LocalMediaPath.resolve(qc['photo_path'] as String)!;
    final voiceNow = LocalMediaPath.resolve(qc['voice_note_path'] as String)!;
    expect(p.isWithin(fresh.root.path, photoNow), isTrue);
    expect(
      await File(photoNow).readAsBytes(),
      List.generate(5000, (i) => i % 251),
    );
    expect(await File(voiceNow).readAsBytes(), [1, 2, 3, 4]);

    final settings = fresh.settingsDt.readSettings();
    expect(settings.themeMode, 'dark');
    expect(settings.languageCode, 'en');
    expect(settings.defaultExtrasRaw, 'gas,power');
    expect(settings.hapticsEnabled, isFalse);
    expect(settings.hourlyValueCup, 500);
    expect(settings.notificationPermRaw, 'denied');
    expect(fresh.onboardingDt.readState().hasCompletedWelcome, isTrue);
    expect(fresh.notifications.cancelAllCalls, 1);
    expect(fresh.cache.listSync(), isEmpty);
    expect(fresh.leftovers(), isEmpty);
    expect(await kept.exists(), isTrue, reason: 'nunca borra la copia elegida');
  });

  test('una base de versión vieja se recupera y se migra', () async {
    final phone = await _Phone.create(root, 'tel');
    await phone.addProduct('old', 'De antes');
    // Deja la base como la tenía la app en v5.
    await phone.db.db.execute(
      'ALTER TABLE batches DROP COLUMN stage_paused_at',
    );
    await phone.dropOrders();
    await phone.db.db.setVersion(5);
    // Copiada desde `.pre_sample`: la base viva ya se habría migrado al abrir.
    await phone.db.backupBeforeSample();
    await phone.prefs.setBool(OnboardingDt.sampleActiveKey, true);
    expect(await phone.db.db.getVersion(), 11);

    final zip = await phone.repo.createBackup();
    final manifest =
        jsonDecode(
              utf8.decode(
                ZipDecoder()
                    .decodeBytes(await File(zip).readAsBytes())
                    .find('manifest.json')!
                    .readBytes()!,
              ),
            )
            as Map<String, Object?>;
    expect(manifest['schemaVersion'], 5);
    expect(
      (manifest['settings']! as Map).keys,
      isNot(contains('notificationPermRaw')),
    );

    await phone.repo.checkBackup(zip);
    await phone.repo.restoreCheckedBackup();
    expect(await phone.productNames(), ['De antes']);
    expect(await phone.db.db.getVersion(), 11);
    await phone.db.db.rawQuery('SELECT stage_paused_at FROM batches');
  });

  test('una copia de la versión 6 se recupera sin perder recetas', () async {
    final phone = await _Phone.create(root, 'tel');
    await SampleDataSeeder.seed(phone.db);
    for (final column in ['preparation_notes', 'source_url']) {
      await phone.db.db.execute(
        'ALTER TABLE recipe_versions DROP COLUMN $column',
      );
    }
    await phone.dropOrders();
    await phone.db.db.setVersion(6);
    final before = await phone.dump();
    await phone.db.close();
    final zip = await _writeZip(root, {
      'manifest.json': _json(_manifest(schema: 6)),
      'recetas.db': await File(phone.dbPath).readAsBytes(),
    });

    final fresh = await _Phone.create(root, 'nuevo');
    await fresh.repo.checkBackup(zip);
    await fresh.repo.restoreCheckedBackup();
    expect(await fresh.db.db.getVersion(), 11);
    final after = await fresh.dump();
    expect(after['recipe_versions'], [
      for (final row in before['recipe_versions']!)
        {
          ...row,
          'preparation_notes': null,
          'source_url': null,
          'work_minutes': null,
        },
    ]);
    final expected = _withoutWorkTime(before)..remove('recipe_versions');
    after.remove('recipe_versions');
    expect(after, {
      ...expected,
      'orders': isEmpty,
      'order_lines': isEmpty,
      'bake_plan_items': isEmpty,
    });
  });

  test(
    'una copia de la versión 9, sin tiempo de trabajo, se recupera',
    () async {
      final phone = await _Phone.create(root, 'tel');
      await SampleDataSeeder.seed(phone.db);
      await phone.dropWorkTime();
      await phone.db.db.setVersion(9);
      final before = await phone.dump();
      await phone.db.close();
      // Hecha por la app de antes: sus ajustes no dicen nada de la hora.
      final zip = await _writeZip(root, {
        'manifest.json': _json({
          ..._manifest(schema: 9),
          'settings': {'themeMode': 'dark', 'hapticsEnabled': false},
        }),
        'recetas.db': await File(phone.dbPath).readAsBytes(),
      });

      final fresh = await _Phone.create(
        root,
        'nuevo',
        prefs: {SettingsDt.hourlyValueKey: 500},
      );
      await fresh.repo.checkBackup(zip);
      await fresh.repo.restoreCheckedBackup();
      expect(await fresh.db.db.getVersion(), 11);
      expect(await fresh.dump(), _withoutWorkTime(before));
      final settings = fresh.settingsDt.readSettings();
      expect(settings.themeMode, 'dark');
      // Como los demás ajustes: queda como estaba en la copia, apagado.
      expect(settings.hourlyValueCup, isNull);
    },
  );

  test(
    'una copia de la versión 10, sin sitios de compra, se recupera',
    () async {
      final phone = await _Phone.create(root, 'tel');
      await SampleDataSeeder.seed(phone.db);
      await phone.dropPurchasePlace();
      await phone.db.db.setVersion(10);
      final before = await phone.dump();
      await phone.db.close();
      final zip = await _writeZip(root, {
        'manifest.json': _json(_manifest(schema: 10)),
        'recetas.db': await File(phone.dbPath).readAsBytes(),
      });

      final fresh = await _Phone.create(root, 'nuevo');
      await fresh.repo.checkBackup(zip);
      await fresh.repo.restoreCheckedBackup();
      expect(await fresh.db.db.getVersion(), 11);
      expect(await fresh.dump(), _withoutPurchasePlace(before));
    },
  );

  test('una copia de la versión 8, sin plan, se recupera igual', () async {
    final phone = await _Phone.create(root, 'tel');
    await SampleDataSeeder.seed(phone.db);
    await phone.db.db.insert('orders', {
      'id': 'o',
      'customer_name': 'María',
      'due_day': '2026-12-31',
      'status': 'pending',
      'created_at': 1,
      'updated_at': 1,
    });
    await phone.dropPlan();
    await phone.db.db.setVersion(8);
    final before = await phone.dump();
    await phone.db.close();
    final zip = await _writeZip(root, {
      'manifest.json': _json(_manifest(schema: 8)),
      'recetas.db': await File(phone.dbPath).readAsBytes(),
    });

    // La misma actualización que recibe quien ya tiene la app.
    await phone.db.init();
    expect(await phone.db.db.getVersion(), 11);
    expect(await phone.dump(), {
      ..._withoutWorkTime(before),
      'bake_plan_items': isEmpty,
    });

    final fresh = await _Phone.create(root, 'nuevo');
    await fresh.repo.checkBackup(zip);
    await fresh.repo.restoreCheckedBackup();
    expect(await fresh.db.db.getVersion(), 11);
    expect(await fresh.dump(), {
      ..._withoutWorkTime(before),
      'bake_plan_items': isEmpty,
    });
    // Y ya se puede planear en ella.
    await fresh.db.db.insert('bake_plan_items', {
      'id': 'p',
      'version_id': before['recipe_versions']!.first['id'],
      'multiplier': 1.0,
      'created_at': 1,
    });
  });

  test('una copia de la versión 7, sin encargos, se recupera igual', () async {
    final phone = await _Phone.create(root, 'tel');
    await SampleDataSeeder.seed(phone.db);
    await phone.dropOrders();
    await phone.db.db.setVersion(7);
    final before = await phone.dump();
    await phone.db.close();
    final zip = await _writeZip(root, {
      'manifest.json': _json(_manifest(schema: 7)),
      'recetas.db': await File(phone.dbPath).readAsBytes(),
    });

    final fresh = await _Phone.create(root, 'nuevo');
    await fresh.repo.checkBackup(zip);
    await fresh.repo.restoreCheckedBackup();
    expect(await fresh.db.db.getVersion(), 11);
    expect(await fresh.dump(), {
      ..._withoutWorkTime(before),
      'orders': isEmpty,
      'order_lines': isEmpty,
      'bake_plan_items': isEmpty,
    });
    // Y ya se pueden anotar encargos en ella.
    final product = before['products']!.first['id']! as String;
    await fresh.db.db.insert('orders', {
      'id': 'o',
      'customer_name': 'María',
      'due_day': '2026-12-31',
      'status': 'pending',
      'created_at': 1,
      'updated_at': 1,
    });
    await fresh.db.db.insert('order_lines', {
      'id': 'l',
      'order_id': 'o',
      'product_id': product,
      'units': 1,
      'unit_price_cup': 1,
    });
  });

  group('rechaza sin tocar lo que hay', () {
    late _Phone phone;

    setUp(() async {
      phone = await _Phone.create(root, 'tel');
      await phone.seedOwnData();
    });

    Future<void> expectRejected(String path, BackupError error) async {
      await expectLater(phone.repo.checkBackup(path), _throwsBackup(error));
      await phone.expectOwnDataIntact();
      expect(phone.cache.listSync(), isEmpty);
    }

    test('zip dañado o que no es zip', () async {
      final notZip = File(p.join(root.path, 'x.zip'));
      await notZip.writeAsString('hola');
      await expectRejected(notZip.path, BackupError.invalidFile);
      await notZip.writeAsBytes(const []);
      await expectRejected(notZip.path, BackupError.invalidFile);

      final good = await File(await phone.repo.createBackup()).readAsBytes();
      await notZip.writeAsBytes(good.sublist(0, good.length ~/ 2));
      await expectRejected(notZip.path, BackupError.invalidFile);
    });

    test('un solo byte cambiado en una foto', () async {
      final photo = List.generate(400, (i) => (i * 7) % 256);
      final other = await _Phone.create(root, 'otro');
      await other.addMedia('photo_2.jpg', photo);
      final bytes = await File(await other.repo.createBackup()).readAsBytes();
      // Las fotos van sin comprimir: se encuentran tal cual dentro del zip.
      final start = Iterable<int>.generate(bytes.length - photo.length)
          .firstWhere(
            (i) => List.generate(
              photo.length,
              (j) => bytes[i + j] == photo[j],
            ).every((same) => same),
          );
      bytes[start + 200] ^= 0xFF;
      final path = p.join(root.path, 'tocada.zip');
      await File(path).writeAsBytes(bytes);
      await expectRejected(path, BackupError.invalidFile);
    });

    test('zip sin nuestro manifiesto', () async {
      final db = await validDbBytes('Ajeno');
      await expectRejected(
        await _writeZip(root, {'recetas.db': db}),
        BackupError.invalidFile,
      );
      await expectRejected(
        await _writeZip(root, {
          'manifest.json': _json({..._manifest(), 'app': 'otra'}),
          'recetas.db': db,
        }),
        BackupError.invalidFile,
      );
      await expectRejected(
        await _writeZip(root, {'manifest.json': utf8.encode('[]')}),
        BackupError.invalidFile,
      );
    });

    test('base dañada, vacía o ausente', () async {
      final damaged = await validDbBytes('Ajeno');
      damaged.fillRange(4096, damaged.length, 0x5A);
      for (final db in [
        damaged,
        utf8.encode('esto no es sqlite'),
        <int>[],
        await sqliteBytes(version: 0),
        await sqliteBytes(version: 10),
      ]) {
        await expectRejected(
          await _writeZip(root, {
            'manifest.json': _json(_manifest()),
            'recetas.db': db,
          }),
          BackupError.invalidFile,
        );
      }
      await expectRejected(
        await _writeZip(root, {'manifest.json': _json(_manifest())}),
        BackupError.invalidFile,
      );
    });

    test('hecha con una versión más nueva de la app', () async {
      final db = await validDbBytes('Ajeno');
      for (final manifest in [_manifest(schema: 12), _manifest(format: 2)]) {
        await expectRejected(
          await _writeZip(root, {
            'manifest.json': _json(manifest),
            'recetas.db': db,
          }),
          BackupError.newerVersion,
        );
      }
      // El manifiesto miente: manda la versión real del archivo.
      await expectRejected(
        await _writeZip(root, {
          'manifest.json': _json(_manifest()),
          'recetas.db': await sqliteBytes(
            version: 12,
            statements: ['CREATE TABLE products (id TEXT)'],
          ),
        }),
        BackupError.newerVersion,
      );
    });
  });

  test('ignora entradas con rutas que se salen de la carpeta', () async {
    final phone = await _Phone.create(root, 'tel');
    final zip = await _writeZip(root, {
      'manifest.json': _json(_manifest()),
      'recetas.db': await validDbBytes('Ajeno'),
      'recetas_media/photo_ok.jpg': [1],
      'recetas_media/../../../evil1.txt': [6],
      '../evil2.txt': [6],
      '${root.path}/evil3.txt': [6],
      'recetas_media/sub/evil4.txt': [6],
      r'recetas_media/..\evil5.txt': [6],
      'recetas_media/..': [6],
      'evil6.txt': [6],
    });
    await phone.repo.checkBackup(zip);
    await phone.repo.restoreCheckedBackup();

    expect(await phone.productNames(), ['Ajeno']);
    expect(phone.media.listSync().map((e) => p.basename(e.path)), [
      'photo_ok.jpg',
    ]);
    expect(
      root
          .listSync(recursive: true)
          .where((e) => p.basename(e.path).contains('evil')),
      isEmpty,
    );
  });

  group('datos de ejemplo activos', () {
    test('con .pre_sample exporta los datos reales', () async {
      final phone = await _Phone.create(root, 'tel');
      await phone.addProduct('mine', 'Pan propio');
      await phone.db.backupBeforeSample();
      await SampleDataSeeder.seed(phone.db);
      await phone.onboardingDt.writeState(
        const OnboardingDto(
          hasCompletedWelcome: true,
          isSampleDataActive: true,
        ),
      );
      final zip = await phone.repo.createBackup();
      final kept = await File(zip).copy(p.join(root.path, 'guardada.zip'));

      final other = await _Phone.create(root, 'otro');
      await other.repo.checkBackup(kept.path);
      await other.repo.restoreCheckedBackup();
      expect(await other.productNames(), ['Pan propio']);
    });

    test('sin .pre_sample no hace copia', () async {
      final phone = await _Phone.create(
        root,
        'tel',
        prefs: {OnboardingDt.sampleActiveKey: true},
      );
      await SampleDataSeeder.seed(phone.db);
      await expectLater(
        phone.repo.createBackup(),
        _throwsBackup(BackupError.onlySampleData),
      );
      expect(phone.cache.listSync(), isEmpty);
    });

    test('un .pre_sample olvidado no reemplaza a la base viva', () async {
      final phone = await _Phone.create(root, 'tel');
      await phone.db.backupBeforeSample();
      await phone.addProduct('mine', 'Pan propio');
      final zip = await phone.repo.createBackup();
      await phone.repo.checkBackup(zip);
      await phone.repo.restoreCheckedBackup();
      expect(await phone.productNames(), ['Pan propio']);
    });

    test('recuperar limpia el ejemplo y conserva el permiso', () async {
      final phone = await _Phone.create(
        root,
        'tel',
        prefs: {
          OnboardingDt.sampleActiveKey: true,
          SettingsDt.notificationPermKey: 'granted',
        },
      );
      await phone.addProduct('mine', 'Pan propio');
      await phone.db.backupBeforeSample();
      final zip = await _writeZip(root, {
        'manifest.json': _json(_manifest()),
        'recetas.db': await validDbBytes('Ajeno'),
      });
      // `validDbBytes` reinicia las preferencias simuladas globales, pero este
      // teléfono conserva su propia instancia.
      await phone.repo.checkBackup(zip);
      await phone.repo.restoreCheckedBackup();

      expect(await phone.productNames(), ['Ajeno']);
      expect(await phone.db.hasBackupBeforeSample(), isFalse);
      final state = phone.onboardingDt.readState();
      expect(state.isSampleDataActive, isFalse);
      expect(state.hasCompletedWelcome, isTrue);
      expect(phone.settingsDt.readSettings().notificationPermRaw, 'granted');
      expect(
        Directory(
          p.dirname(phone.dbPath),
        ).listSync().map((e) => p.basename(e.path)),
        ['recetas.db'],
      );
    });
  });

  test('cancelar tras revisar no deja archivos preparados', () async {
    final phone = await _Phone.create(root, 'tel');
    await phone.seedOwnData();
    await phone.repo.checkBackup(await phone.repo.createBackup());
    // Preparada al lado de su destino: un `rename` desde caché puede fallar en
    // Android por cruzar de sistema de archivos.
    expect(
      phone.leftovers(),
      unorderedEquals(['recetas.db.incoming', 'recetas_media.incoming']),
    );
    await phone.repo.discardCheckedBackup();
    await phone.expectOwnDataIntact();
  });

  group('fallo a mitad del cambio', () {
    test('no revive restos de una recuperación anterior', () async {
      final phone = await _Phone.create(root, 'tel');
      await phone.seedOwnData();
      await File(
        '${phone.dbPath}.pre_sample.pre_restore',
      ).writeAsString('resto viejo');
      await phone.repo.checkBackup(await phone.repo.createBackup());
      await expectLater(
        phone.backupDt.swapStaged(
          beforeCommit: () async => throw StateError('fallo'),
        ),
        throwsStateError,
      );
      expect(await phone.db.hasBackupBeforeSample(), isFalse);
      await phone.expectOwnDataIntact();
    });

    test('si la base recuperada no abre, vuelve todo como estaba', () async {
      final phone = await _Phone.create(
        root,
        'tel',
        prefs: {OnboardingDt.sampleActiveKey: true},
      );
      await phone.seedOwnData();
      await phone.db.backupBeforeSample();
      // Sana y con `products`, pero la migración desde v4 falla: sin `supplies`.
      final zip = await _writeZip(root, {
        'manifest.json': _json(_manifest(schema: 4)),
        'recetas.db': await sqliteBytes(
          version: 4,
          statements: ['CREATE TABLE products (id TEXT)'],
        ),
        'recetas_media/photo_other.jpg': [1],
      });
      await phone.repo.checkBackup(zip);
      await expectLater(
        phone.repo.restoreCheckedBackup(),
        _throwsBackup(BackupError.failed),
      );
      await phone.expectOwnDataIntact();
      expect(await phone.db.hasBackupBeforeSample(), isTrue);
      expect(phone.onboardingDt.readState().isSampleDataActive, isTrue);
    });

    test(
      'si falla justo antes de confirmar, también vuelve la media',
      () async {
        final phone = await _Phone.create(root, 'tel');
        await phone.seedOwnData();
        final zip = await _writeZip(root, {
          'manifest.json': _json(_manifest()),
          'recetas.db': await validDbBytes('Ajeno'),
          'recetas_media/photo_other.jpg': [1],
        });
        await phone.backupDt.stageFile(zip);
        await expectLater(
          phone.backupDt.swapStaged(
            beforeCommit: () async => throw StateError('fallo'),
          ),
          throwsStateError,
        );
        await phone.expectOwnDataIntact();
      },
    );

    for (final (sampleActive, hasPreSample) in [
      (true, true),
      (true, false),
      (false, true),
    ]) {
      test('si el sistema mata la app, el próximo arranque recupera '
          '(ejemplo: $sampleActive, .pre_sample: $hasPreSample)', () async {
        final phone = await _Phone.create(
          root,
          'tel',
          prefs: {OnboardingDt.sampleActiveKey: sampleActive},
        );
        await phone.seedOwnData();
        if (hasPreSample) await phone.db.backupBeforeSample();
        final zip = await _writeZip(root, {
          'manifest.json': _json(_manifest()),
          'recetas.db': await validDbBytes('Ajeno'),
          'recetas_media/photo_other.jpg': [1],
        });
        await phone.backupDt.stageFile(zip);
        // Foto del disco y las preferencias en el peor momento: todo cambiado,
        // la marca de ejemplo ya apagada y sin confirmar.
        final crashed = Directory(p.join(root.path, 'muerto'));
        late Map<String, Object> crashedPrefs;
        await phone.backupDt.swapStaged(
          beforeCommit: () async {
            await phone.onboardingDt.writeState(
              const OnboardingDto(
                hasCompletedWelcome: true,
                isSampleDataActive: false,
              ),
            );
            crashedPrefs = {
              for (final key in [
                OnboardingDt.sampleActiveKey,
                BackupDt.sampleBeforeRestoreKey,
              ])
                key: phone.prefs.getBool(key)!,
            };
            await for (final e in phone.root.list(recursive: true)) {
              if (e is! File) continue;
              final to = p.join(
                crashed.path,
                p.relative(e.path, from: phone.root.path),
              );
              await Directory(p.dirname(to)).create(recursive: true);
              await e.copy(to);
            }
          },
        );
        expect(await phone.productNames(), ['Ajeno']);

        final db = LocalDatabaseImplDt(
          databaseFactory: databaseFactoryFfi,
          databasePath: p.join(crashed.path, 'databases', 'recetas.db'),
        );
        addTearDown(db.close);
        SharedPreferences.setMockInitialValues(crashedPrefs);
        final prefs = LocalPreferencesImplDt(
          await SharedPreferences.getInstance(),
        );
        await BackupImplDt(
          db,
          prefs,
          documentsDir: () async =>
              Directory(p.join(crashed.path, 'Documents')),
          tempDir: () async => Directory(p.join(crashed.path, 'cache')),
        ).recoverInterruptedSwap();
        await db.init();

        expect((await db.db.query('products')).single['name'], 'Pan propio');
        expect(
          Directory(
            p.join(crashed.path, 'Documents', LocalMediaPath.folder),
          ).listSync().map((e) => p.basename(e.path)),
          ['photo_mine.jpg'],
        );
        expect(await db.hasBackupBeforeSample(), hasPreSample);
        expect(prefs.getBool(OnboardingDt.sampleActiveKey), sampleActive);
      });
    }
  });

  test(
    'el arranque deshace el cambio a medias antes de abrir la base',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final phone = await _Phone.create(root, 'tel');
      await phone.seedOwnData();
      await phone.db.close();
      await File(phone.dbPath).rename('${phone.dbPath}.pre_restore');
      await phone.media.rename('${phone.media.path}.pre_restore');
      await File('${phone.dbPath}.incoming').writeAsString('resto');
      await Directory('${phone.media.path}.incoming').create();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => p.join(phone.root.path, 'Documents'),
          );

      await initializeDI(dbFactory: databaseFactoryFfi, dbPath: phone.dbPath);
      addTearDown(resetDI);
      final db = getIt<LocalDatabaseDt>().db;
      expect((await db.query('products')).single['name'], 'Pan propio');
      expect(await phone.media.exists(), isTrue);
      expect(phone.leftovers(), isEmpty);
    },
  );

  test('anota la última copia solo si se eligió dónde guardarla', () async {
    final phone = await _Phone.create(root, 'tel');
    expect(phone.repo.lastBackupAt, isNull);

    phone.backupDt.shareAccepted = false;
    var zip = await phone.repo.createBackup();
    expect(await phone.repo.shareBackup(zip), isFalse);
    expect(phone.repo.lastBackupAt, isNull);
    expect(phone.cache.listSync(), isEmpty);

    phone.backupDt.shareAccepted = true;
    zip = await phone.repo.createBackup();
    expect(await phone.repo.shareBackup(zip), isTrue);
    expect(DateTime.now().difference(phone.repo.lastBackupAt!).inMinutes, 0);
  });
}
