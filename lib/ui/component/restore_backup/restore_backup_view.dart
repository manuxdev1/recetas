import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:recetas/ui/component/restore_backup/restore_backup_viewmodel.dart';
import 'package:recetas/ui/widgets/widgets.dart';

// Tiempo de lectura de un aviso de dos frases (no es animación).
const Duration _messageDuration = Duration(seconds: 8);

void showBackupMessage(ScaffoldMessengerState messenger, String message) {
  messenger.showSnackBar(
    SnackBar(duration: _messageDuration, content: Text(message)),
  );
}

/// Elegir archivo → revisarlo → confirmar → recuperar → reiniciar la app.
Future<void> showRestoreBackupFlow(BuildContext context) async {
  final viewModel = getIt<RestoreBackupViewModel>();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final path = await viewModel.pick();
    if (path == null || !context.mounted) return;

    late BackupInfo info;
    await showSteppedProgressSheet(
      context,
      activeTitle: l10n.restoreTitle,
      activeSubtitleBuilder: (_, _, _) => l10n.settingsBackupKeepOpen,
      tasks: [
        (l10n.restoreCheckStep, () async => info = await viewModel.check(path)),
      ],
    );
    if (!context.mounted) return;

    final dates = MaterialLocalizations.of(context);
    final time = dates.formatTimeOfDay(TimeOfDay.fromDateTime(info.createdAt));
    final confirmed = await showAppConfirmSheet(
      context,
      title: l10n.restoreConfirmTitle,
      message: l10n.restoreConfirmBody(
        '${dates.formatShortDate(info.createdAt)}, $time',
      ),
      confirmLabel: l10n.restoreConfirmAction,
      cancelLabel: l10n.actionCancel,
    );
    if (!confirmed || !context.mounted) {
      await viewModel.discard();
      return;
    }

    Future<void>? restoring;
    await showSteppedProgressSheet(
      context,
      activeTitle: l10n.restoreTitle,
      doneTitle: l10n.loadingSaved,
      doneSubtitle: l10n.restoreDone,
      doneActionLabel: l10n.actionClose,
      activeSubtitleBuilder: (_, _, _) => l10n.settingsBackupKeepOpen,
      tasks: [(l10n.restoreSwapStep, () => restoring = viewModel.restore())],
    );
    // Si algo quitó la hoja antes de tiempo, reiniciar ahora cerraría la base a
    // mitad del cambio.
    await restoring;
    viewModel.restartApp();
  } on BackupException catch (e) {
    showBackupMessage(messenger, switch (e.error) {
      BackupError.invalidFile => l10n.restoreErrorInvalid,
      BackupError.recipeFile => l10n.restoreErrorRecipe,
      BackupError.newerVersion => l10n.restoreErrorNewer,
      BackupError.failed ||
      BackupError.onlySampleData => l10n.restoreErrorFailed,
    });
  }
}
