import 'dart:math';

import 'package:recetas/data/model/backup/models.dart';
import 'package:recetas/data/model/settings/models.dart';

/// Contrato del archivo de copia: armarlo, enviarlo, elegirlo y ponerlo en uso.
abstract class BackupDt {
  /// Entrada que identifica al archivo de una copia.
  static const String manifestEntry = 'manifest.json';

  static const String lastBackupKey = 'backup_last_at';

  /// Marca de ejemplo previa al cambio, por si hay que deshacerlo al arrancar.
  static const String sampleBeforeRestoreKey = 'backup_sample_before_restore';

  DateTime? readLastBackup();

  Future<void> writeLastBackup(DateTime date);

  /// Arma el `.zip` en temporales y devuelve su ruta. Con [fromPreSample] usa
  /// los datos reales apartados mientras está activo el ejemplo.
  Future<String> createFile({
    required SettingsDto settings,
    required bool fromPreSample,
  });

  /// `false` si se cerró la hoja del sistema sin elegir destino.
  Future<bool> shareFile(String path, {Rectangle<double>? origin});

  Future<String?> pickFile();

  /// Revisa la copia y la deja preparada junto a los datos, sin tocarlos.
  Future<BackupManifestDto> stageFile(String path);

  /// Pone en uso la copia preparada por [stageFile]. Ante cualquier fallo,
  /// incluido uno de [beforeCommit], vuelve todo a como estaba y relanza.
  Future<void> swapStaged({required Future<void> Function() beforeCommit});

  /// Deshace un cambio que quedó a medias porque el sistema cerró la app.
  /// Debe correr antes de abrir la base: si no, se crearía una vacía.
  Future<void> recoverInterruptedSwap();

  /// Borra los temporales y la copia preparada que no se llegó a usar.
  Future<void> clearTemp();
}
