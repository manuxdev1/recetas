import 'package:sqflite/sqflite.dart';

/// Contrato de acceso a la base de datos SQLite local.
/// Ninguna capa fuera de `data/datasource/` debe importar ni usar [Database].
abstract class LocalDatabaseDt {
  /// Sufijo de los archivos originales apartados mientras se recupera una copia.
  static const String asideSuffix = '.pre_restore';

  /// Sufijo de los datos ya revisados que esperan reemplazar a los actuales.
  static const String incomingSuffix = '.incoming';

  Database get db;

  /// Versión de esquema que entiende esta versión de la app.
  int get schemaVersion;

  Future<void> init();

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action);

  Future<void> clearAllData();

  /// Hay productos, insumos, ventas u otra actividad del usuario.
  Future<bool> hasBusinessData();

  /// Copia de seguridad previa a cargar el sample de la guía.
  Future<void> backupBeforeSample();

  Future<bool> hasBackupBeforeSample();

  /// Restaura la copia y la elimina.
  Future<void> restoreBackupBeforeSample();

  Future<void> deleteBackupBeforeSample();

  /// Copia la base a [targetPath]. Con [fromPreSample] copia los datos reales
  /// apartados mientras está activo el ejemplo.
  Future<void> copyTo(String targetPath, {bool fromPreSample = false});

  /// Devuelve la versión de esquema del archivo si es una base sana de la app;
  /// si no, lanza [FormatException] o [DatabaseException].
  Future<int> verifyFile(String filePath);

  /// Dónde dejar la base que va a reemplazar a la actual. Está en su misma
  /// carpeta: en Android, un `rename` desde la caché puede fallar.
  Future<String> incomingPath();

  /// Aparta la base actual y abre en su lugar la de [incomingPath]. Hasta
  /// llamar a [commitReplace] se puede deshacer con [rollbackReplace].
  Future<void> beginReplace();

  /// Hay una base apartada sin confirmar.
  Future<bool> hasPendingReplace();

  Future<void> commitReplace();

  /// Vuelve a poner la base apartada; queda cerrada hasta llamar a [init].
  Future<void> rollbackReplace();

  Future<void> close();
}
