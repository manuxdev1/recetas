import 'package:recetas/app/app_restart.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:recetas/domain/repository/backup/repositories.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de recuperar una copia, compartido por S01 y S02.
class RestoreBackupViewModel extends BaseViewModel {
  RestoreBackupViewModel(this._backupRepository);

  final BackupRepository _backupRepository;

  Future<String?> pick() => _backupRepository.pickBackup();

  Future<BackupInfo> check(String path) => _backupRepository.checkBackup(path);

  Future<void> restore() => _backupRepository.restoreCheckedBackup();

  Future<void> discard() => _backupRepository.discardCheckedBackup();

  void restartApp() => appRestartRequests.value++;
}
