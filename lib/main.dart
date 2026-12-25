import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:recetas/app/app_restart.dart';
import 'package:recetas/app/app_view.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RecetasBootstrap());
}

/// Arranca L1 de inmediato en pantalla mientras se inicializa DI/SQLite en
/// segundo plano, y lo repite cuando [appRestartRequests] pide rehacer la app.
class RecetasBootstrap extends HookWidget {
  const RecetasBootstrap({super.key, this.initialize = initializeDI});

  /// Se reemplaza solo en pruebas.
  final Future<void> Function() initialize;

  @override
  Widget build(BuildContext context) {
    final ready = useState(false);
    // Con otra clave, L1 vuelve a empezar en vez de quedar ya desvanecido.
    final launch = useState(0);

    useEffect(() {
      var alive = true;

      Future<void> start() async {
        await initialize();
        if (alive) ready.value = true;
      }

      Future<void> restart() async {
        ready.value = false;
        launch.value++;
        // El árbol anterior debe desmontarse antes de rehacer DI: comparten la
        // GlobalKey del navegador y sus ViewModels usan estos repositorios.
        await WidgetsBinding.instance.endOfFrame;
        await resetDI();
        await start();
      }

      unawaited(start());
      appRestartRequests.addListener(restart);
      return () {
        alive = false;
        appRestartRequests.removeListener(restart);
      };
    }, const []);

    return MediaQuery.fromView(
      view: View.of(context),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Theme(
          data: AppTheme.light(),
          child: AppLaunchSplash(
            key: ValueKey(launch.value),
            isReady: ready.value,
            child: ready.value ? const RecetasApp() : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
