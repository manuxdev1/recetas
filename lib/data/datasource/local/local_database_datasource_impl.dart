import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:recetas/data/datasource/local/local_database_datasource.dart';
import 'package:sqflite/sqflite.dart';

/// Implementación SQLite de [LocalDatabaseDt].
/// Permite inyectar [databaseFactory] y [databasePath] para pruebas en memoria.
class LocalDatabaseImplDt implements LocalDatabaseDt {
  LocalDatabaseImplDt({DatabaseFactory? databaseFactory, String? databasePath})
    : _customFactory = databaseFactory,
      _customPath = databasePath;

  static const String _dbName = 'recetas.db';
  static const int _dbVersion = 11;
  static const String _backupSuffix = '.pre_sample';

  /// Archivos que acompañan a la base y se mueven con ella al reemplazarla.
  static const List<String> _companionSuffixes = [
    '-wal',
    '-shm',
    '-journal',
    _backupSuffix,
  ];

  final DatabaseFactory? _customFactory;
  final String? _customPath;

  Database? _db;
  String? _resolvedPath;

  @override
  Database get db {
    final instance = _db;
    if (instance == null || !instance.isOpen) {
      throw StateError(
        'LocalDatabaseImplDt no fue inicializada; llama a init() primero.',
      );
    }
    return instance;
  }

  @override
  int get schemaVersion => _dbVersion;

  DatabaseFactory get _factory => _customFactory ?? databaseFactory;

  /// Ruta del archivo, disponible también antes de [init].
  Future<String> _filePath() async => _resolvedPath ??=
      _customPath ?? p.join(await _factory.getDatabasesPath(), _dbName);

  @override
  Future<void> init() async {
    if (_db != null && _db!.isOpen) return;

    final path = await _filePath();

    _db = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createV2Tables(database);
    }
    if (oldVersion < 3) {
      await _createV3Changes(database);
    }
    if (oldVersion < 4) {
      await _createV4Changes(database);
    }
    if (oldVersion < 5) {
      await _createV5Changes(database);
    }
    if (oldVersion < 6) {
      await _createV6Changes(database);
    }
    if (oldVersion < 7) {
      await _createV7Changes(database);
    }
    if (oldVersion < 8) {
      await _createV8Changes(database);
    }
    if (oldVersion < 9) {
      await _createV9Changes(database);
    }
    if (oldVersion < 10) {
      await _createV10Changes(database);
    }
    if (oldVersion < 11) {
      await _createV11Changes(database);
    }
  }

  Future<void> _onCreate(Database database, int version) async {
    await database.execute('''
      CREATE TABLE exchange_rates (
        id TEXT PRIMARY KEY,
        rate_cup_per_usd INTEGER NOT NULL,
        recorded_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE supplies (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        buy_unit TEXT NOT NULL,
        last_price_cup INTEGER NOT NULL,
        previous_price_cup INTEGER,
        last_purchased_at INTEGER,
        stock_quantity REAL NOT NULL DEFAULT 0,
        min_stock REAL NOT NULL DEFAULT 0
      )
    ''');

    await database.execute('''
      CREATE TABLE supply_purchases (
        id TEXT PRIMARY KEY,
        supply_id TEXT NOT NULL REFERENCES supplies(id) ON DELETE CASCADE,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        total_paid_cup INTEGER NOT NULL,
        unit_price_cup INTEGER NOT NULL,
        purchased_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        photo_key TEXT,
        unit_name TEXT NOT NULL,
        shelf_life_days INTEGER NOT NULL,
        default_price_cup INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await database.execute('''
      CREATE TABLE recipe_versions (
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        code TEXT NOT NULL,
        title TEXT NOT NULL,
        expected_yield INTEGER NOT NULL,
        is_best INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE recipe_ingredients (
        id TEXT PRIMARY KEY,
        version_id TEXT NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
        supply_id TEXT NOT NULL REFERENCES supplies(id),
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await database.execute('''
      CREATE TABLE recipe_stages (
        id TEXT PRIMARY KEY,
        version_id TEXT NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
        stage_index INTEGER NOT NULL,
        name TEXT NOT NULL,
        temperature_note TEXT NOT NULL,
        minutes INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE batches (
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL REFERENCES products(id),
        version_id TEXT NOT NULL REFERENCES recipe_versions(id),
        batch_number INTEGER NOT NULL,
        multiplier REAL NOT NULL DEFAULT 1.0,
        expected_units INTEGER NOT NULL,
        status TEXT NOT NULL,
        current_stage_index INTEGER NOT NULL DEFAULT 0,
        stage_started_at INTEGER,
        stage_ends_at INTEGER,
        started_at INTEGER NOT NULL,
        finished_baking_at INTEGER,
        completed_at INTEGER,
        ingredients_cost_cup INTEGER NOT NULL,
        extras_cost_cup INTEGER NOT NULL,
        total_cost_cup INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE batch_ingredients (
        id TEXT PRIMARY KEY,
        batch_id TEXT NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        supply_id TEXT,
        supply_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        frozen_unit_price_cup INTEGER NOT NULL,
        line_cost_cup INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE batch_extra_costs (
        id TEXT PRIMARY KEY,
        batch_id TEXT NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        label TEXT NOT NULL,
        amount_cup INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE batch_stages (
        id TEXT PRIMARY KEY,
        batch_id TEXT NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        stage_index INTEGER NOT NULL,
        name TEXT NOT NULL,
        temperature_note TEXT NOT NULL,
        minutes INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE quality_checks (
        batch_id TEXT PRIMARY KEY REFERENCES batches(id) ON DELETE CASCADE,
        good_units INTEGER NOT NULL,
        defective_units INTEGER NOT NULL,
        rating INTEGER NOT NULL,
        liked_tags TEXT NOT NULL,
        missed_tags TEXT NOT NULL,
        next_change_note TEXT,
        voice_note_duration_sec INTEGER,
        voice_note_path TEXT,
        voice_bars_json TEXT,
        has_photo INTEGER NOT NULL DEFAULT 0,
        photo_path TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE selling_points (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL DEFAULT 'storefront',
        phone TEXT,
        pays_on_delivery INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await database.execute('''
      CREATE TABLE deliveries (
        id TEXT PRIMARY KEY,
        selling_point_id TEXT NOT NULL REFERENCES selling_points(id),
        batch_id TEXT NOT NULL REFERENCES batches(id),
        product_id TEXT NOT NULL REFERENCES products(id),
        units_delivered INTEGER NOT NULL,
        unit_price_cup INTEGER NOT NULL,
        delivered_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE settlements (
        id TEXT PRIMARY KEY,
        selling_point_id TEXT NOT NULL REFERENCES selling_points(id),
        delivery_id TEXT REFERENCES deliveries(id),
        units_sold INTEGER NOT NULL,
        units_lost INTEGER NOT NULL,
        units_returned INTEGER NOT NULL DEFAULT 0,
        expected_amount_cup INTEGER NOT NULL,
        received_amount_cup INTEGER NOT NULL,
        settled_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE sales (
        id TEXT PRIMARY KEY,
        sale_group_id TEXT,
        batch_id TEXT NOT NULL REFERENCES batches(id),
        product_id TEXT NOT NULL REFERENCES products(id),
        units_sold INTEGER NOT NULL,
        total_amount_cup INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        sold_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE losses (
        id TEXT PRIMARY KEY,
        batch_id TEXT NOT NULL REFERENCES batches(id),
        product_id TEXT NOT NULL REFERENCES products(id),
        selling_point_id TEXT,
        units_lost INTEGER NOT NULL,
        reason TEXT NOT NULL,
        recorded_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE dismissed_alerts (
        alert_key TEXT PRIMARY KEY,
        dismissed_at INTEGER NOT NULL
      )
    ''');

    await _createV2Tables(database);
    await _createV3Changes(database);
    await _createV4Changes(database);
    await _createV5Changes(database);
    await _createV6Changes(database);
    await _createV7Changes(database);
    await _createV8Changes(database);
    await _createV9Changes(database);
    await _createV10Changes(database);
    await _createV11Changes(database);
  }

  /// Incorpora dónde se hizo cada compra. `NULL` es «sin anotar». No tiene que
  /// ver con `selling_points`, que es donde se vende.
  Future<void> _createV11Changes(Database database) async {
    final cols = await database.rawQuery('PRAGMA table_info(supply_purchases)');
    if (!cols.any((c) => c['name'] == 'purchase_place')) {
      await database.execute(
        'ALTER TABLE supply_purchases ADD COLUMN purchase_place TEXT',
      );
    }
  }

  /// Incorpora los minutos de trabajo de cada receta y de cada tanda. `NULL` es
  /// «sin anotar»; no participan en ningún costo.
  Future<void> _createV10Changes(Database database) async {
    for (final table in ['recipe_versions', 'batches']) {
      final cols = await database.rawQuery('PRAGMA table_info($table)');
      if (!cols.any((c) => c['name'] == 'work_minutes')) {
        await database.execute(
          'ALTER TABLE $table ADD COLUMN work_minutes INTEGER',
        );
      }
    }
  }

  /// Incorpora «Voy a hornear». Cada fila es una horneada; borrar la versión de
  /// la receta también la quita del plan. El día va como en los encargos.
  Future<void> _createV9Changes(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS bake_plan_items (
        id TEXT PRIMARY KEY,
        version_id TEXT NOT NULL REFERENCES recipe_versions(id) ON DELETE CASCADE,
        multiplier REAL NOT NULL,
        day TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  /// Incorpora los encargos de clientes. Un producto con encargos no se puede
  /// borrar. El día va como texto `AAAA-MM-DD` para no depender de la zona
  /// horaria; `advance_received_at` y `closed_at` dicen en qué día cuenta cada
  /// movimiento de dinero.
  Future<void> _createV8Changes(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS orders (
        id TEXT PRIMARY KEY,
        customer_name TEXT NOT NULL,
        contact TEXT,
        note TEXT,
        due_day TEXT NOT NULL,
        due_minutes INTEGER,
        status TEXT NOT NULL,
        advance_cup INTEGER NOT NULL DEFAULT 0,
        advance_method TEXT,
        advance_received_at INTEGER,
        advance_kept INTEGER NOT NULL DEFAULT 0,
        closed_at INTEGER,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS order_lines (
        id TEXT PRIMARY KEY,
        order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        product_id TEXT NOT NULL REFERENCES products(id),
        units INTEGER NOT NULL,
        unit_price_cup INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Incorpora cómo se hace cada receta y la página de donde salió (S42/S43).
  Future<void> _createV7Changes(Database database) async {
    final cols = await database.rawQuery('PRAGMA table_info(recipe_versions)');
    for (final column in ['preparation_notes', 'source_url']) {
      if (!cols.any((c) => c['name'] == column)) {
        await database.execute(
          'ALTER TABLE recipe_versions ADD COLUMN $column TEXT',
        );
      }
    }
  }

  /// Incorpora la pausa del temporizador de horno (S24).
  Future<void> _createV6Changes(Database database) async {
    final cols = await database.rawQuery('PRAGMA table_info(batches)');
    if (!cols.any((c) => c['name'] == 'stage_paused_at')) {
      await database.execute(
        'ALTER TABLE batches ADD COLUMN stage_paused_at INTEGER',
      );
    }
  }

  /// Crea tablas incorporadas en la versión 2 (equivalencias y precios por lugar).
  Future<void> _createV2Tables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS supply_conversions (
        id TEXT PRIMARY KEY,
        supply_id TEXT NOT NULL REFERENCES supplies(id) ON DELETE CASCADE,
        recipe_unit TEXT NOT NULL,
        units_per_buy_unit REAL NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS selling_point_prices (
        selling_point_id TEXT NOT NULL REFERENCES selling_points(id) ON DELETE CASCADE,
        product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        unit_price_cup INTEGER NOT NULL,
        PRIMARY KEY (selling_point_id, product_id)
      )
    ''');
  }

  /// Incorpora tabla de cambios/percances de tanda (S29) y columna de grupo de venta (S32/S33).
  Future<void> _createV3Changes(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS batch_events (
        id TEXT PRIMARY KEY,
        batch_id TEXT NOT NULL REFERENCES batches(id) ON DELETE CASCADE,
        kind TEXT NOT NULL,
        supply_id TEXT,
        supply_name TEXT,
        unit TEXT,
        delta_value REAL NOT NULL,
        base_value REAL,
        cost_delta_cup INTEGER NOT NULL,
        units_delta INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    final saleCols = await database.rawQuery('PRAGMA table_info(sales)');
    final hasSaleGroup = saleCols.any((c) => c['name'] == 'sale_group_id');
    if (!hasSaleGroup) {
      await database.execute('ALTER TABLE sales ADD COLUMN sale_group_id TEXT');
    }
  }

  /// Incorpora ruta persistida del archivo de nota de voz real en control de calidad (S25/S27).
  Future<void> _createV4Changes(Database database) async {
    final qcCols = await database.rawQuery('PRAGMA table_info(quality_checks)');
    final hasVoicePath = qcCols.any((c) => c['name'] == 'voice_note_path');
    if (!hasVoicePath) {
      await database.execute(
        'ALTER TABLE quality_checks ADD COLUMN voice_note_path TEXT',
      );
    }
  }

  /// Incorpora control de almacén (stock y mínimo por insumo + historial de movimientos).
  Future<void> _createV5Changes(Database database) async {
    final supCols = await database.rawQuery('PRAGMA table_info(supplies)');
    final hasStock = supCols.any((c) => c['name'] == 'stock_quantity');
    if (!hasStock) {
      await database.execute(
        'ALTER TABLE supplies ADD COLUMN stock_quantity REAL NOT NULL DEFAULT 0',
      );
    }
    final hasMinStock = supCols.any((c) => c['name'] == 'min_stock');
    if (!hasMinStock) {
      await database.execute(
        'ALTER TABLE supplies ADD COLUMN min_stock REAL NOT NULL DEFAULT 0',
      );
    }

    await database.execute('''
      CREATE TABLE IF NOT EXISTS supply_movements (
        id TEXT PRIMARY KEY,
        supply_id TEXT NOT NULL REFERENCES supplies(id) ON DELETE CASCADE,
        kind TEXT NOT NULL,
        delta_qty REAL NOT NULL,
        resulting_stock REAL NOT NULL,
        cost_impact_cup INTEGER NOT NULL DEFAULT 0,
        batch_id TEXT,
        purchase_id TEXT,
        note TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await database.execute('''
      CREATE INDEX IF NOT EXISTS idx_supply_movements_supply_time
      ON supply_movements (supply_id, created_at DESC)
    ''');
  }

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return db.transaction(action);
  }

  @override
  Future<void> clearAllData() async {
    await db.transaction((txn) async {
      const tables = [
        'dismissed_alerts',
        'bake_plan_items',
        'order_lines',
        'orders',
        'losses',
        'sales',
        'settlements',
        'deliveries',
        'selling_point_prices',
        'selling_points',
        'quality_checks',
        'batch_events',
        'batch_stages',
        'batch_extra_costs',
        'batch_ingredients',
        'batches',
        'recipe_stages',
        'recipe_ingredients',
        'recipe_versions',
        'products',
        'supply_movements',
        'supply_conversions',
        'supply_purchases',
        'supplies',
        'exchange_rates',
      ];
      for (final table in tables) {
        await txn.delete(table);
      }
    });
  }

  @override
  Future<bool> hasBusinessData() async {
    final database = db;
    const probes = <String>[
      'products',
      'supplies',
      'batches',
      'sales',
      'deliveries',
      'selling_points',
      'supply_purchases',
      'orders',
      'bake_plan_items',
    ];
    for (final table in probes) {
      final rows = await database.rawQuery('SELECT 1 FROM $table LIMIT 1');
      if (rows.isNotEmpty) return true;
    }
    return false;
  }

  bool get _supportsFileBackup {
    final path = _resolvedPath;
    return path != null && path.isNotEmpty && path != ':memory:';
  }

  String? get _backupPath {
    final path = _resolvedPath;
    if (path == null) return null;
    return '$path$_backupSuffix';
  }

  @override
  Future<void> backupBeforeSample() async {
    if (!_supportsFileBackup) return;
    final path = _resolvedPath!;
    final backupPath = _backupPath!;
    // No sobrescribe un backup previo (protege datos reales).
    if (await File(backupPath).exists()) return;

    // Cerrar fuerza checkpoint del WAL sobre el archivo principal.
    await close();
    final source = File(path);
    if (await source.exists()) {
      await source.copy(backupPath);
    }
    await init();
  }

  @override
  Future<bool> hasBackupBeforeSample() async =>
      File('${await _filePath()}$_backupSuffix').exists();

  @override
  Future<void> restoreBackupBeforeSample() async {
    if (!_supportsFileBackup) {
      await clearAllData();
      return;
    }
    final path = _resolvedPath!;
    final backupPath = _backupPath!;
    final backup = File(backupPath);
    if (!await backup.exists()) {
      await clearAllData();
      return;
    }

    await close();
    await _deleteDbFiles(path);
    await backup.copy(path);
    await backup.delete();
    await init();
  }

  @override
  Future<void> deleteBackupBeforeSample() async {
    final backupPath = _backupPath;
    if (backupPath == null) return;
    final backup = File(backupPath);
    if (await backup.exists()) {
      await backup.delete();
    }
  }

  Future<void> _deleteDbFiles(String path) async {
    for (final filePath in [path, '$path-wal', '$path-shm']) {
      await _deleteIfExists(filePath);
    }
  }

  @override
  Future<void> copyTo(String targetPath, {bool fromPreSample = false}) async {
    final path = await _filePath();
    if (fromPreSample) {
      await File('$path$_backupSuffix').copy(targetPath);
      return;
    }
    // Cerrar fuerza checkpoint del WAL sobre el archivo principal.
    await close();
    try {
      await File(path).copy(targetPath);
    } finally {
      await init();
    }
  }

  @override
  Future<int> verifyFile(String filePath) async {
    final database = await _factory.openDatabase(
      filePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    try {
      final check = await database.rawQuery('PRAGMA integrity_check');
      if (check.isEmpty || check.first.values.first != 'ok') {
        throw const FormatException('Base dañada');
      }
      final version = await database.getVersion();
      // Una base vacía también es «sana», pero al abrirla la app quedaría en
      // blanco: exige versión y una tabla nuestra.
      if (version < 1) throw const FormatException('Base sin versión');
      await database.rawQuery('SELECT 1 FROM products LIMIT 1');
      return version;
    } finally {
      await database.close();
    }
  }

  @override
  Future<String> incomingPath() async =>
      '${await _filePath()}${LocalDatabaseDt.incomingSuffix}';

  @override
  Future<void> beginReplace() async {
    final path = await _filePath();
    // Sin un cambio pendiente, estos restos son de uno ya confirmado: si este
    // se deshiciera, volverían junto a una base que no es la suya.
    for (final suffix in _companionSuffixes) {
      await _deleteIfExists('$path$suffix${LocalDatabaseDt.asideSuffix}');
    }
    await close();
    // Primero la base principal: que esté apartada es la señal de «cambio sin
    // confirmar» si el sistema cierra la app a la mitad.
    await File(path).rename('$path${LocalDatabaseDt.asideSuffix}');
    for (final suffix in _companionSuffixes) {
      await _renameIfExists(
        '$path$suffix',
        '$path$suffix${LocalDatabaseDt.asideSuffix}',
      );
    }
    await File(await incomingPath()).rename(path);
    await init();
    // Falla aquí, y no más tarde en pantalla, si faltan tablas principales.
    await hasBusinessData();
  }

  @override
  Future<bool> hasPendingReplace() async =>
      File('${await _filePath()}${LocalDatabaseDt.asideSuffix}').exists();

  @override
  Future<void> commitReplace() async {
    final path = await _filePath();
    await File('$path${LocalDatabaseDt.asideSuffix}').delete();
    for (final suffix in _companionSuffixes) {
      try {
        await _deleteIfExists('$path$suffix${LocalDatabaseDt.asideSuffix}');
      } catch (_) {
        // El cambio ya quedó firme; un resto suelto no lo invalida.
      }
    }
  }

  @override
  Future<void> rollbackReplace() async {
    await close();
    final path = await _filePath();
    // Sin base principal en su lugar, los acompañantes que haya son los
    // originales que no se llegaron a apartar.
    if (await File(path).exists()) {
      for (final suffix in [..._companionSuffixes, '']) {
        await _deleteIfExists('$path$suffix');
      }
    }
    for (final suffix in [..._companionSuffixes, '']) {
      await _renameIfExists(
        '$path$suffix${LocalDatabaseDt.asideSuffix}',
        '$path$suffix',
      );
    }
  }

  Future<void> _renameIfExists(String from, String to) async {
    final file = File(from);
    if (await file.exists()) await file.rename(to);
  }

  Future<void> _deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> close() async {
    final instance = _db;
    _db = null;
    if (instance != null && instance.isOpen) {
      await instance.close();
    }
  }
}
