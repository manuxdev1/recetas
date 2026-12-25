import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de «¿Qué horneo hoy?»: hasta tres consejos y lo que conviene
/// esperar.
class BakeAdviceViewModel extends BaseViewModel with NavigatorMixin {
  BakeAdviceViewModel(this._planRepository, this._catalogRepository) {
    _planSub = _planRepository.watchChanges.listen((_) => load());
  }

  final BakePlanRepository _planRepository;
  final CatalogRepository _catalogRepository;
  late final StreamSubscription<void> _planSub;

  BakeAdvice? _advice;
  bool _hasError = false;
  bool _isWorking = false;
  int _loads = 0;

  BakeAdvice get advice => _advice ?? const BakeAdvice();
  bool get hasLoaded => _advice != null;
  @override
  bool get hasError => _hasError;
  bool get isWorking => _isWorking;

  Future<void> load() async {
    final current = ++_loads;
    _hasError = false;
    try {
      final advice = await runBusyFuture(_planRepository.getAdvice());
      // Dos cambios seguidos: manda la última lectura.
      if (current != _loads) return;
      _advice = advice;
    } catch (_) {
      if (current != _loads) return;
      _hasError = true;
    }
    notifyListeners();
  }

  /// Una sola acción a la vez, para que un doble toque no agregue dos veces.
  Future<bool> _run(Future<void> Function() action) async {
    if (_isWorking) return true;
    _isWorking = true;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    } finally {
      _isWorking = false;
      if (!disposed) notifyListeners();
    }
  }

  /// Agrega todas las horneadas y abre el plan, que dice qué comprar.
  Future<bool> addToPlan(BakeAdviceItem item) => _run(() async {
    await _planRepository.addItems(item.toDrafts());
    unawaited(navigationService.navigateToBakePlanView());
  });

  /// Abre el flujo de siempre con la versión y el tamaño puestos.
  Future<bool> bake(BakeAdviceItem item) => _run(() async {
    final detail = await _catalogRepository.getVersionDetail(
      item.version!.versionId,
    );
    if (detail == null) throw StateError('Versión borrada: ${item.version}');
    unawaited(
      navigationService.navigateToBakeIngredientsView(
        draft: buildBatchDraftFromDetail(detail, multiplier: item.bakeNow!),
        previousBatchNumber: detail.previousBatchNumber,
        inheritedStages: detail.inheritedStagesFromPreviousBatch,
      ),
    );
  });

  void openPlan() => navigationService.navigateToBakePlanView();

  void openProduct(String productId) =>
      navigationService.navigateToProductDetailView(productId: productId);

  void goBack() => navigationService.back();

  @override
  void dispose() {
    _planSub.cancel();
    super.dispose();
  }
}
