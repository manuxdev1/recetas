import 'dart:math';

import 'package:recetas/data/datasource/backup/datasources.dart';
import 'package:recetas/data/datasource/device/datasources.dart';
import 'package:recetas/data/datasource/onboarding/datasources.dart';
import 'package:recetas/data/datasource/settings/datasources.dart';
import 'package:recetas/data/model/backup/models.dart';
import 'package:recetas/data/model/onboarding/models.dart';
import 'package:recetas/data/model/settings/models.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:recetas/domain/repository/backup/repositories.dart';

/// Implementación de [BackupRepository]. Escribe ajustes y bienvenida directo en
/// sus DataSources: tras recuperar, la app se reinicia y los vuelve a leer.
class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(
    this._backup,
    this._settings,
    this._onboarding,
    this._notifications,
  );

  final BackupDt _backup;
  final SettingsDt _settings;
  final OnboardingDt _onboarding;
  final NotificationsDt _notifications;

  BackupManifestDto? _checked;

  @override
  DateTime? get lastBackupAt => _backup.readLastBackup();

  @override
  Future<String> createBackup() => _guard(() async {
    final sampleActive = _onboarding.readState().isSampleDataActive;
    if (sampleActive && !await _onboarding.hasBackupBeforeSample()) {
      throw const BackupException(BackupError.onlySampleData);
    }
    return _backup.createFile(
      settings: _settings.readSettings(),
      fromPreSample: sampleActive,
    );
  });

  @override
  Future<bool> shareBackup(String path, {Rectangle<double>? origin}) =>
      _guard(() async {
        final shared = await _backup.shareFile(path, origin: origin);
        if (shared) {
          // El archivo queda en temporales hasta la próxima copia: la app que
          // lo recibe puede seguir leyéndolo.
          await _backup.writeLastBackup(DateTime.now());
        } else {
          await _backup.clearTemp();
        }
        return shared;
      });

  @override
  Future<String?> pickBackup() => _guard(_backup.pickFile);

  @override
  Future<BackupInfo> checkBackup(String path) => _guard(() async {
    final manifest = await _backup.stageFile(path);
    _checked = manifest;
    return manifest.toDomain();
  });

  @override
  Future<void> restoreCheckedBackup() => _guard(() async {
    final manifest = _checked!;
    final previousState = _onboarding.readState();
    try {
      await _backup.swapStaged(
        // Antes de confirmar: si la app muriera después con la marca de ejemplo
        // puesta, «Empezar limpio» borraría lo recuperado.
        beforeCommit: () => _onboarding.writeState(
          const OnboardingDto(
            hasCompletedWelcome: true,
            isSampleDataActive: false,
          ),
        ),
      );
    } catch (_) {
      await _onboarding.writeState(previousState);
      rethrow;
    }

    // Los datos ya están a salvo: un fallo aquí no puede contarse como «no se
    // recuperó nada».
    try {
      await _writeSettings(manifest.settings);
      await _notifications.cancelAll();
      await discardCheckedBackup();
    } catch (_) {}
  });

  Future<void> _writeSettings(SettingsDto raw) async {
    // Pasa por dominio para descartar valores desconocidos.
    final dto = SettingsDto.fromDomain(raw.toDomain());
    await _settings.writeThemeMode(dto.themeMode!);
    await _settings.writeLanguageCode(dto.languageCode);
    await _settings.writeDefaultExtrasRaw(dto.defaultExtrasRaw!);
    await _settings.writeHapticsEnabled(dto.hapticsEnabled!);
    await _settings.writeHourlyValue(dto.hourlyValueCup);
  }

  @override
  Future<void> discardCheckedBackup() {
    _checked = null;
    return _backup.clearTemp();
  }

  /// Traduce cualquier fallo a [BackupException] y no deja temporales.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      try {
        await discardCheckedBackup();
      } catch (_) {}
      if (error is BackupException) rethrow;
      throw const BackupException(BackupError.failed);
    }
  }
}
