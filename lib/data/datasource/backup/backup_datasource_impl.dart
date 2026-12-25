import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/data/datasource/backup/backup_datasource.dart';
import 'package:recetas/data/datasource/local/datasources.dart';
import 'package:recetas/data/datasource/onboarding/datasources.dart';
import 'package:recetas/data/model/backup/models.dart';
import 'package:recetas/data/model/settings/models.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

/// Implementación de [BackupDt] con un `.zip` común: manifiesto, base SQLite y
/// la carpeta de fotos y notas de voz. Las carpetas se inyectan en pruebas.
class BackupImplDt implements BackupDt {
  BackupImplDt(
    this._database,
    this._prefs, {
    Future<Directory> Function() documentsDir =
        getApplicationDocumentsDirectory,
    Future<Directory> Function() tempDir = getTemporaryDirectory,
  }) : _documentsDir = documentsDir,
       _tempDir = tempDir;

  static const String _manifestEntry = 'manifest.json';
  static const String _databaseEntry = 'recetas.db';
  static const String _mediaPrefix = '${LocalMediaPath.folder}/';
  static const int _maxManifestBytes = 64 * 1024;

  final LocalDatabaseDt _database;
  final LocalPreferencesDt _prefs;
  final Future<Directory> Function() _documentsDir;
  final Future<Directory> Function() _tempDir;

  /// Copia del archivo elegido que el selector dejó en nuestros temporales.
  String? _pickedTempPath;

  Future<Directory> _workDir() async =>
      Directory(p.join((await _tempDir()).path, 'recetas_backup'));

  Future<Directory> _mediaDir() async =>
      Directory(p.join((await _documentsDir()).path, LocalMediaPath.folder));

  Future<Directory> _incomingMediaDir() async =>
      Directory('${(await _mediaDir()).path}${LocalDatabaseDt.incomingSuffix}');

  @override
  DateTime? readLastBackup() {
    final ms = _prefs.getInt(BackupDt.lastBackupKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  Future<void> writeLastBackup(DateTime date) =>
      _prefs.setInt(BackupDt.lastBackupKey, date.millisecondsSinceEpoch);

  @override
  Future<String> createFile({
    required SettingsDto settings,
    required bool fromPreSample,
  }) async {
    await clearTemp();
    final work = await _workDir();
    await work.create(recursive: true);

    final databaseCopy = File(p.join(work.path, _databaseEntry));
    await _database.copyTo(databaseCopy.path, fromPreSample: fromPreSample);
    // Una copia que no se podría recuperar es peor que un error ahora.
    final schemaVersion = await _database.verifyFile(databaseCopy.path);

    final now = DateTime.now();
    final day = now.toIso8601String().substring(0, 10);
    final zipPath = p.join(work.path, 'recetas-copia-$day.zip');
    final manifest = BackupManifestDto(
      formatVersion: BackupManifestDto.currentFormatVersion,
      schemaVersion: schemaVersion,
      createdAt: now,
      settings: settings,
    );
    final zip = ZipFileEncoder()..create(zipPath);
    try {
      zip.addArchiveFile(
        ArchiveFile.string(_manifestEntry, jsonEncode(manifest.toJson())),
      );
      await zip.addFile(databaseCopy, _databaseEntry);
      final media = await _mediaDir();
      if (await media.exists()) {
        await for (final file in media.list(followLinks: false)) {
          if (file is! File) continue;
          // Fotos y audios ya vienen comprimidos: se guardan tal cual.
          await zip.addFile(
            file,
            '$_mediaPrefix${p.basename(file.path)}',
            ZipFileEncoder.store,
          );
        }
      }
    } finally {
      await zip.close();
    }
    await databaseCopy.delete();
    return zipPath;
  }

  @override
  Future<bool> shareFile(String path, {Rectangle<double>? origin}) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/zip')],
        sharePositionOrigin: origin == null
            ? null
            : Rect.fromLTWH(
                origin.left,
                origin.top,
                origin.width,
                origin.height,
              ),
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<String?> pickFile() async {
    await clearTemp();
    // Sin filtro de tipo: algunos chats y nubes de Android entregan el zip como
    // archivo genérico y no se podría elegir. Lo que valga lo decide [stageFile].
    final picked = (await FilePicker.pickFile())?.path;
    if (picked == null) return null;
    // Solo se podrá borrar si es la copia temporal del selector (Android); en
    // cualquier otro lugar podría ser el archivo original del usuario.
    if (p.isWithin((await _tempDir()).path, picked)) {
      _pickedTempPath = picked;
    }
    return picked;
  }

  @override
  Future<BackupManifestDto> stageFile(String path) async {
    await _deleteIncoming();
    final databasePath = await _database.incomingPath();
    final media = await _incomingMediaDir();
    await media.create(recursive: true);

    try {
      final manifest = await _extract(
        path,
        databasePath: databasePath,
        mediaPath: media.path,
      );
      if (!await File(databasePath).exists()) {
        throw const FormatException('La copia no trae la base');
      }
      // El manifiesto es solo una promesa: manda la versión real del archivo.
      final version = await _database.verifyFile(databasePath);
      if (version > _database.schemaVersion) {
        throw const BackupException(BackupError.newerVersion);
      }
      return manifest;
    } on FormatException {
      throw const BackupException(BackupError.invalidFile);
    } on DatabaseException {
      throw const BackupException(BackupError.invalidFile);
    } on RangeError {
      throw const BackupException(BackupError.invalidFile);
    } on TypeError {
      throw const BackupException(BackupError.invalidFile);
    }
  }

  /// Extrae las entradas conocidas comprobando su CRC.
  Future<BackupManifestDto> _extract(
    String zipPath, {
    required String databasePath,
    required String mediaPath,
  }) async {
    final input = InputFileStream(zipPath);
    try {
      final archive = ZipDecoder().decodeStream(input, verify: true);
      final manifestFile = archive.find(_manifestEntry);
      if (manifestFile == null || manifestFile.size > _maxManifestBytes) {
        throw const FormatException('Falta el manifiesto');
      }
      final manifest = BackupManifestDto.fromJson(
        jsonDecode(utf8.decode(manifestFile.readBytes()!)),
      );
      if (manifest.formatVersion > BackupManifestDto.currentFormatVersion ||
          manifest.schemaVersion > _database.schemaVersion) {
        throw const BackupException(BackupError.newerVersion);
      }

      for (final entry in archive) {
        if (!entry.isFile || entry.isSymbolicLink) continue;
        final String target;
        if (entry.name == _databaseEntry) {
          target = databasePath;
        } else if (_mediaFileName(entry.name) case final name?) {
          target = p.join(mediaPath, name);
        } else {
          continue;
        }
        final output = OutputFileStream(target);
        try {
          entry.writeContent(output);
        } finally {
          await output.close();
        }
      }
      return manifest;
    } finally {
      await input.close();
    }
  }

  /// Nombre del archivo si la entrada está suelta en la carpeta de fotos y
  /// audios; `null` para cualquier ruta anidada, absoluta o con `..`.
  static String? _mediaFileName(String entryName) {
    if (!entryName.startsWith(_mediaPrefix)) return null;
    final name = entryName.substring(_mediaPrefix.length);
    final isPlain =
        name.isNotEmpty &&
        name != '.' &&
        name != '..' &&
        !name.contains('/') &&
        !name.contains(r'\');
    return isPlain ? name : null;
  }

  @override
  Future<void> swapStaged({
    required Future<void> Function() beforeCommit,
  }) async {
    final media = await _mediaDir();
    final mediaAside = _asideOf(media);
    try {
      // Un intento anterior sin deshacer guarda los originales: primero vuelven.
      await _rollBack();
      if (await mediaAside.exists()) await mediaAside.delete(recursive: true);
      await media.create(recursive: true);
      await _prefs.setBool(
        BackupDt.sampleBeforeRestoreKey,
        _prefs.getBool(OnboardingDt.sampleActiveKey) ?? false,
      );

      await _database.beginReplace();
      await media.rename(mediaAside.path);
      await (await _incomingMediaDir()).rename(media.path);
      await beforeCommit();
      await _database.commitReplace();
    } catch (_) {
      await _rollBack();
      await _database.init();
      rethrow;
    }

    try {
      await _prefs.remove(BackupDt.sampleBeforeRestoreKey);
      await mediaAside.delete(recursive: true);
    } catch (_) {
      // El cambio ya quedó firme; los restos se borran en la próxima copia.
    }
  }

  static Directory _asideOf(Directory media) =>
      Directory('${media.path}${LocalDatabaseDt.asideSuffix}');

  /// La base apartada es la señal de «cambio sin confirmar» y por eso vuelve al
  /// final: si esto se corta a la mitad, se puede repetir.
  Future<void> _rollBack() async {
    if (!await _database.hasPendingReplace()) return;
    final media = await _mediaDir();
    final mediaAside = _asideOf(media);
    if (await mediaAside.exists()) {
      if (await media.exists()) await media.delete(recursive: true);
      await mediaAside.rename(media.path);
    }
    await _database.rollbackReplace();
  }

  @override
  Future<void> recoverInterruptedSwap() async {
    if (await _database.hasPendingReplace()) {
      await _rollBack();
      // La marca pudo apagarse antes de confirmar: vuelve con sus datos.
      await _prefs.setBool(
        OnboardingDt.sampleActiveKey,
        _prefs.getBool(BackupDt.sampleBeforeRestoreKey) ?? false,
      );
    }
    try {
      await _deleteIncoming();
    } catch (_) {
      // Limpiar restos nunca debe impedir que la app abra.
    }
  }

  Future<void> _deleteIncoming() async {
    final database = File(await _database.incomingPath());
    if (await database.exists()) await database.delete();
    final media = await _incomingMediaDir();
    if (await media.exists()) await media.delete(recursive: true);
  }

  @override
  Future<void> clearTemp() async {
    await _deleteIncoming();
    final work = await _workDir();
    if (await work.exists()) await work.delete(recursive: true);
    final picked = _pickedTempPath;
    _pickedTempPath = null;
    if (picked != null && await File(picked).exists()) {
      await File(picked).delete();
    }
  }
}
