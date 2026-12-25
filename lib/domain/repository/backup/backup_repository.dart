import 'dart:math';

import 'package:recetas/domain/model/backup/models.dart';

/// Contrato de dominio para guardar y recuperar una copia completa de los datos.
/// Todos los fallos salen como [BackupException] y dejan intactos los datos.
abstract class BackupRepository {
  /// Última copia que salió de este teléfono, o `null` si no hay ninguna.
  DateTime? get lastBackupAt;

  /// Arma el archivo de la copia y devuelve su ruta temporal.
  Future<String> createBackup();

  /// Abre la hoja del sistema para enviar o guardar la copia. [origin] ubica la
  /// hoja en iPad. Devuelve `false` si se cerró sin elegir destino.
  Future<bool> shareBackup(String path, {Rectangle<double>? origin});

  /// Abre el selector de archivos; `null` si se canceló.
  Future<String?> pickBackup();

  /// Revisa la copia completa sin tocar los datos actuales.
  Future<BackupInfo> checkBackup(String path);

  /// Reemplaza los datos de este teléfono con la copia revisada. Después hay
  /// que reiniciar la app: los repositorios siguen con los datos anteriores.
  Future<void> restoreCheckedBackup();

  /// Borra los archivos temporales si no se va a recuperar la copia revisada.
  Future<void> discardCheckedBackup();
}
