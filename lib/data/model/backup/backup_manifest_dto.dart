import 'package:recetas/data/model/settings/models.dart';
import 'package:recetas/domain/model/backup/models.dart';

/// DTO de `manifest.json`: identifica la copia y lleva los ajustes portables.
class BackupManifestDto {
  const BackupManifestDto({
    required this.formatVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.settings,
  });

  /// Lanza [FormatException] o [TypeError] si no es un manifiesto nuestro.
  factory BackupManifestDto.fromJson(Object? json) {
    if (json is! Map<String, Object?> || json['app'] != _appMarker) {
      throw const FormatException('No es una copia de Recetas');
    }
    return BackupManifestDto(
      formatVersion: json['formatVersion']! as int,
      schemaVersion: json['schemaVersion']! as int,
      createdAt: DateTime.parse(json['createdAt']! as String),
      settings: SettingsDto.fromMap(json['settings']! as Map<String, Object?>),
    );
  }

  static const String _appMarker = 'recetas';
  static const int currentFormatVersion = 1;

  final int formatVersion;

  /// Versión real de la base incluida, no la de la app que hizo la copia.
  final int schemaVersion;
  final DateTime createdAt;
  final SettingsDto settings;

  Map<String, Object?> toJson() => {
    'app': _appMarker,
    'formatVersion': formatVersion,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    // El permiso de avisos es de cada teléfono: no viaja en la copia.
    'settings': settings.toMap()..remove('notificationPermRaw'),
  };

  BackupInfo toDomain() => BackupInfo(createdAt: createdAt.toLocal());
}
