import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app_restart.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/backup/models.dart';
import 'package:recetas/domain/repository/backup/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/main.dart';
import 'package:recetas/ui/screen/settings/screens.dart';
import 'package:recetas/ui/screen/welcome/screens.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeBackupRepository implements BackupRepository {
  BackupError? createError;
  BackupError? checkError;
  BackupError? restoreError;
  bool shareResult = true;
  Rectangle<double>? shareOrigin;
  Completer<void>? restoreGate;
  int restored = 0;
  int discarded = 0;

  @override
  DateTime? lastBackupAt;

  @override
  Future<String> createBackup() async {
    if (createError != null) throw BackupException(createError!);
    return '/tmp/copia.zip';
  }

  @override
  Future<bool> shareBackup(String path, {Rectangle<double>? origin}) async {
    shareOrigin = origin;
    if (shareResult) lastBackupAt = DateTime(2026, 12, 25, 9);
    return shareResult;
  }

  @override
  Future<String?> pickBackup() async => '/tmp/copia.zip';

  @override
  Future<BackupInfo> checkBackup(String path) async {
    if (checkError != null) throw BackupException(checkError!);
    return BackupInfo(createdAt: DateTime(2026, 11, 3, 14, 30));
  }

  @override
  Future<void> restoreCheckedBackup() async {
    await restoreGate?.future;
    if (restoreError != null) throw BackupException(restoreError!);
    restored++;
  }

  @override
  Future<void> discardCheckedBackup() async => discarded++;
}

void main() {
  late _FakeBackupRepository backup;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    backup = _FakeBackupRepository();
    getIt.unregister<BackupRepository>();
    getIt.registerSingleton<BackupRepository>(backup);
  });

  tearDown(resetDI);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Widget host(Widget home) => MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(host(const SettingsView()));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Recuperar una copia'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('S02 guarda una copia y muestra cuándo fue la última', (
    tester,
  ) async {
    await openSettings(tester);
    expect(find.text('Aún no tienes ninguna copia'), findsOneWidget);

    backup.shareResult = false;
    await tester.tap(find.text('Guardar una copia'));
    await settle(tester);
    expect(find.textContaining('No guardaste la copia'), findsOneWidget);
    expect(find.text('Aún no tienes ninguna copia'), findsOneWidget);
    expect(backup.shareOrigin!.width, greaterThan(0));

    backup.shareResult = true;
    await tester.tap(find.text('Guardar una copia'));
    await settle(tester);
    expect(find.text('Última copia: 25 dic 2026'), findsOneWidget);
  });

  testWidgets('S02 explica por qué no hizo la copia', (tester) async {
    await openSettings(tester);
    backup.createError = BackupError.onlySampleData;
    await tester.tap(find.text('Guardar una copia'));
    await settle(tester);
    expect(find.textContaining('solo hay datos de ejemplo'), findsOneWidget);
    expect(backup.shareOrigin, isNull);
  });

  testWidgets('S02 recupera solo tras confirmar y luego reinicia la app', (
    tester,
  ) async {
    await openSettings(tester);
    final restarts = appRestartRequests.value;

    await tester.tap(find.text('Recuperar una copia'));
    await settle(tester);
    expect(find.textContaining('3 nov 2026'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await settle(tester);
    expect(backup.restored, 0);
    expect(backup.discarded, 1);
    expect(appRestartRequests.value, restarts);

    await tester.tap(find.text('Recuperar una copia'));
    await settle(tester);
    backup.restoreGate = Completer<void>();
    await tester.tap(find.text('Recuperar'));
    await settle(tester);
    // Atrás no puede cerrar la hoja con el cambio a medias.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Poniendo tus datos de vuelta…'), findsOneWidget);
    expect(appRestartRequests.value, restarts);

    backup.restoreGate!.complete();
    await settle(tester);
    expect(backup.restored, 1);
    expect(appRestartRequests.value, restarts);
    // Terminado, cerrar con atrás también reinicia.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(appRestartRequests.value, restarts + 1);
  });

  testWidgets('S02 distingue los motivos de una recuperación fallida', (
    tester,
  ) async {
    await openSettings(tester);
    final restarts = appRestartRequests.value;

    for (final (error, message) in [
      (BackupError.invalidFile, 'no es una copia de Recetas'),
      (BackupError.newerVersion, 'versión más nueva'),
      (BackupError.failed, 'sigue igual'),
    ]) {
      backup.checkError = error;
      await tester.tap(find.text('Recuperar una copia'));
      await settle(tester);
      expect(find.textContaining(message), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.text('Recuperar una copia')),
      ).clearSnackBars();
      await tester.pumpAndSettle();
    }

    backup
      ..checkError = null
      ..restoreError = BackupError.failed;
    await tester.tap(find.text('Recuperar una copia'));
    await settle(tester);
    await tester.tap(find.text('Recuperar'));
    await settle(tester);
    expect(find.textContaining('sigue igual'), findsOneWidget);
    expect(find.text('Poniendo tus datos de vuelta…'), findsNothing);
    expect(appRestartRequests.value, restarts);
  });

  testWidgets('S01 ofrece recuperar una copia, salvo al cerrar la guía', (
    tester,
  ) async {
    await tester.pumpWidget(host(const WelcomeView()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya tengo una copia'));
    await settle(tester);
    expect(find.text('¿Recuperar esta copia?'), findsOneWidget);

    await tester.pumpWidget(host(const WelcomeView(afterGuide: true)));
    await tester.pumpAndSettle();
    expect(find.text('Ya tengo una copia'), findsNothing);
  });

  testWidgets('RecetasBootstrap rehace DI y la app al pedir un reinicio', (
    tester,
  ) async {
    var boots = 0;
    await tester.runAsync(resetDI);
    await tester.pumpWidget(
      RecetasBootstrap(
        initialize: () async {
          boots++;
          await initializeDI(
            dbFactory: databaseFactoryFfi,
            dbPath: inMemoryDatabasePath,
          );
          await getIt<SettingsRepository>().setLanguageCode('es');
        },
      ),
    );
    await settle(tester);
    expect(find.text('Empezar con mi primera receta'), findsOneWidget);
    // Deja que L1 termine de irse: al reiniciar tiene que volver a aparecer.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(AppStartupSplash), findsNothing);
    final oldCatalog = getIt<CatalogRepository>();

    appRestartRequests.value++;
    await tester.pump();
    expect(find.text('Empezar con mi primera receta'), findsNothing);
    expect(find.byType(AppStartupSplash), findsOneWidget);

    await settle(tester);
    expect(boots, 2);
    expect(find.text('Empezar con mi primera receta'), findsOneWidget);
    expect(getIt<CatalogRepository>(), isNot(same(oldCatalog)));
  });
}
