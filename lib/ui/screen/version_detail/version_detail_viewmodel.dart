import 'dart:async';
import 'dart:math';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

enum VersionDetailTab { recipe, history }

/// ViewModel de S42 Detalle de versión (costo de hoy, receta e historial).
class VersionDetailViewModel extends BaseViewModel with NavigatorMixin {
  VersionDetailViewModel(
    this._catalogRepository,
    this._shareRepository,
    this._planRepository,
    this._settingsRepository,
  ) {
    _catalogSub = _catalogRepository.watchChanges.listen(
      (_) => unawaited(load()),
    );
  }

  final CatalogRepository _catalogRepository;
  final RecipeShareRepository _shareRepository;
  final BakePlanRepository _planRepository;
  final SettingsRepository _settingsRepository;
  StreamSubscription<void>? _catalogSub;

  late String _versionId;
  VersionFullStats? _stats;
  VersionDetailTab _tab = VersionDetailTab.recipe;
  bool _hasLoaded = false;
  bool _hasError = false;

  VersionFullStats? get stats => _stats;
  VersionDetailTab get tab => _tab;
  bool get hasLoaded => _hasLoaded;
  @override
  bool get hasError => _hasError;

  /// Lo que vale su hora; `null` si no usa lo del tiempo y no se muestra.
  int? get hourlyValueCup => _settingsRepository.current.hourlyValueCup;

  /// `false` si no se pudo guardar.
  Future<bool> saveWorkMinutes(int minutes) async {
    try {
      await _catalogRepository.updateVersionWorkMinutes(
        versionId: _versionId,
        minutes: minutes,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> init(String versionId) async {
    _versionId = versionId;
    await load();
  }

  Future<void> load() async {
    _hasError = false;
    try {
      _stats = await runBusyFuture(
        _catalogRepository.getVersionFullStats(_versionId),
      );
      _hasLoaded = true;
      notifyListeners();
    } catch (_) {
      _hasError = true;
      notifyListeners();
    }
  }

  void setTab(VersionDetailTab next) {
    if (_tab == next) return;
    _tab = next;
    notifyListeners();
  }

  void openEditVersion() {
    final s = _stats;
    if (s == null) return;
    navigationService.navigateToVersionEditorView(
      productId: s.product.id,
      baseVersionId: s.summary.id,
    );
  }

  Future<void> bakeThisVersion() async {
    final detail = await runBusyFuture(
      _catalogRepository.getVersionDetail(_versionId),
    );
    if (detail == null) return;
    await navigationService.navigateToBakeIngredientsView(
      draft: buildBatchDraftFromDetail(detail),
      previousBatchNumber: detail.previousBatchNumber,
      inheritedStages: detail.inheritedStagesFromPreviousBatch,
    );
  }

  /// Registra una tanda ya hecha con esta versión (sin temporizador).
  Future<void> recordAlreadyBaked() async {
    final detail = await runBusyFuture(
      _catalogRepository.getVersionDetail(_versionId),
    );
    if (detail == null) return;
    await navigationService.navigateToRecordBatchView(
      draft: buildBatchDraftFromDetail(detail),
    );
  }

  bool _isSharing = false;
  bool get isSharing => _isSharing;

  /// `false` si no se pudo preparar el archivo. Cerrar la hoja no es un fallo.
  Future<bool> shareRecipe(Rectangle<double> origin) async {
    if (_isSharing) return true;
    _isSharing = true;
    notifyListeners();
    try {
      await _shareRepository.shareRecipe(_versionId, origin: origin);
      return true;
    } on RecipeFileException {
      return false;
    } finally {
      _isSharing = false;
      if (!disposed) notifyListeners();
    }
  }

  void openBatchDetail(String batchId) {
    navigationService.navigateToBatchDetailView(batchId: batchId);
  }

  /// Está en «Voy a hornear» y borrarla la quita de ahí.
  Future<bool> isPlanned() async => (await _planRepository.getItems()).any(
    (item) => item.versionId == _versionId,
  );

  /// Borra la versión si no tiene tandas y no es la única del producto.
  /// La UI muestra el snack y luego hace [goBack] si el resultado es `deleted`.
  Future<DeleteRecipeVersionResult> deleteVersion() {
    return runBusyFuture(
      _catalogRepository.deleteRecipeVersion(_versionId),
      busyObject: 'version_detail_delete',
    );
  }

  void goBack() => navigationService.back();

  @override
  void dispose() {
    _catalogSub?.cancel();
    super.dispose();
  }
}
