import 'dart:async';

import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/device/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/device/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/guide/guide.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de Compré (S53) para registrar compras de insumos y calcular su
/// impacto directo en las recetas.
class QuickPurchaseViewModel extends BaseViewModel with NavigatorMixin {
  QuickPurchaseViewModel(
    this._catalogRepository,
    this._notificationsRepository,
  );

  final CatalogRepository _catalogRepository;
  final NotificationsRepository _notificationsRepository;

  List<Supply> _supplies = const [];
  Map<String, Map<String, double>> _conversionsBySupply = const {};
  String? _selectedSupplyId;
  List<String> _queue = const [];
  int _queueIndex = 0;

  /// Lo que falta para el plan; cada uno sale al comprarlo.
  Map<String, double> _plannedQuantities = {};
  double _quantity = 1.0;
  int _totalPaidCup = 500;
  int _usdRate = 980;
  SupplyRecipeImpact? _recipeImpact;
  RecordedSupplyPurchase? _lastSaved;
  List<String> _recentPlaces = const [];
  String _place = '';

  /// Insumo al que corresponden la cantidad y el total de ahora. Al cambiar de
  /// insumo tardan un momento en llegar los suyos.
  String? _filledSupplyId;

  /// Lo que se ve ya está guardado.
  bool _isSaved = false;

  /// Guardando y, en serie, pasando a la compra siguiente.
  bool _isSaving = false;

  /// Recién guardado: el segundo toque de un toque doble no debe caer en el
  /// botón que acaba de cambiar.
  bool _isSettling = false;

  /// No es una animación: es lo que puede tardar el segundo toque.
  static const Duration doubleTapWindow = Duration(milliseconds: 300);

  List<Supply> get supplies => _supplies;
  String? get selectedSupplyId => _selectedSupplyId;
  double get quantity => _quantity;
  int get totalPaidCup => _totalPaidCup;
  int get usdRate => _usdRate;
  SupplyRecipeImpact? get recipeImpact => _recipeImpact;
  bool get isSaved => _isSaved;

  /// Sitios donde compró antes, primero el más reciente.
  List<String> get recentPlaces => _recentPlaces;

  /// Dónde lo compró, tal como se ve en pantalla. En serie se queda puesto.
  String get place => _place;

  /// El sitio tal como queda guardado: como lo escribió la primera vez.
  String? get savedPlace => purchasePlaceName(_place, _recentPlaces);

  bool isSelectedPlace(String name) => plainText(name) == plainText(_place);

  bool get canSave =>
      !_isSaved &&
      !_isSaving &&
      !_isSettling &&
      _filledSupplyId != null &&
      _filledSupplyId == selectedSupply?.id &&
      _quantity > 0 &&
      _totalPaidCup > 0;

  /// Guardada la última: solo queda cerrar o cambiar algo para anotar otra.
  bool get isDone => _isSaved && !hasNextInQueue;
  bool get canClose => isDone && !_isSaving && !_isSettling;

  bool get isQueueMode => _queue.length > 1;
  int get queuePosition => _queueIndex + 1;
  int get queueTotal => _queue.length;
  bool get hasNextInQueue => isQueueMode && _queueIndex + 1 < _queue.length;

  /// Tamaño de paso al tocar − / + según la unidad del insumo.
  double get quantityStep {
    final unit = selectedSupply?.buyUnit.toLowerCase().trim() ?? '';
    if (unit == 'u' || unit == 'g' || unit == 'ml') return 1.0;
    return 0.5;
  }

  /// Stock total proyectado en almacén tras guardar esta compra.
  double get previewNewStock =>
      (selectedSupply?.stockQuantity ?? 0.0) + (_isSaved ? 0 : _quantity);

  /// Equivalencias propias del insumo elegido.
  Map<String, double> get selectedConversions =>
      _conversionsBySupply[selectedSupply?.id] ?? const {};

  /// Indica si un envase se puede pasar a la unidad del insumo elegido.
  bool get canUsePackage {
    final sup = selectedSupply;
    return sup != null &&
        PackageOffer.unitsFor(sup.buyUnit, selectedConversions).isNotEmpty;
  }

  Supply? get selectedSupply {
    for (final s in _supplies) {
      if (s.id == _selectedSupplyId) return s;
    }
    return _supplies.isNotEmpty ? _supplies.first : null;
  }

  int get unitPriceCup =>
      _quantity > 0 ? (_totalPaidCup / _quantity).round() : _totalPaidCup;

  int get priceDeltaPct {
    final sup = selectedSupply;
    if (sup == null || sup.lastPriceCup <= 0) return 0;
    return (((unitPriceCup - sup.lastPriceCup) / sup.lastPriceCup) * 100)
        .round();
  }

  Future<void> init({
    String? initialSupplyId,
    List<String>? queuedSupplyIds,
    Map<String, double>? plannedQuantities,
    double? initialQuantity,
    int? initialTotalCup,
  }) async {
    _plannedQuantities = {...?plannedQuantities};
    _queue = queuedSupplyIds ?? const [];
    _queueIndex = 0;
    final firstId = _queue.isNotEmpty ? _queue.first : initialSupplyId;
    await load(initialSupplyId: firstId);
    if (initialQuantity != null && initialTotalCup != null) {
      await _setPurchase(initialQuantity, initialTotalCup);
    }
    // Avisa a la guía: los controles ya están montados.
    notifyGuideSegmentReady('quick_purchase');
  }

  Future<void> load({String? initialSupplyId}) async {
    _supplies = await runBusyFuture(
      _catalogRepository.getAllSupplies(),
      busyObject: 'purchase_load',
    );
    _conversionsBySupply = await _catalogRepository.getConversionsBySupplyIds([
      for (final s in _supplies) s.id,
    ]);
    final rate = await _catalogRepository.getLatestUsdRate();
    _usdRate = rate?.rateCupPerUsd ?? 980;
    _recentPlaces = await _catalogRepository.getPurchasePlaces();

    if (_supplies.isNotEmpty) {
      final targetId = initialSupplyId ?? _selectedSupplyId;
      final match = _supplies.where((s) => s.id == targetId).toList();
      final chosen = match.isNotEmpty ? match.first : _supplies.first;
      final changed = _selectedSupplyId != chosen.id;
      _selectedSupplyId = chosen.id;
      if (changed) {
        await _prefillForSupply(chosen);
      } else {
        await _refreshImpact();
      }
    } else {
      _selectedSupplyId = null;
      _recipeImpact = null;
    }
    notifyListeners();
  }

  Future<void> selectSupply(String supplyId) async {
    if (_selectedSupplyId == supplyId) return;
    _selectedSupplyId = supplyId;
    _markChanged();
    final sup = selectedSupply;
    if (sup != null) {
      await _prefillForSupply(sup);
    }
    notifyListeners();
  }

  void _markChanged() {
    _isSaved = false;
    _isSettling = false;
  }

  void setPlace(String next) {
    if (_isSaved || next == _place) return;
    _place = next;
    notifyListeners();
  }

  Future<void> _prefillForSupply(Supply supply) async {
    final lastQty =
        _plannedQuantities[supply.id] ??
        await _catalogRepository.getLastPurchaseQuantity(supply.id);
    // Mientras tanto tocó otro insumo.
    if (_selectedSupplyId != supply.id) return;
    _quantity = (lastQty != null && lastQty > 0)
        ? double.parse(lastQty.toStringAsFixed(2))
        : 1.0;
    _totalPaidCup = (_quantity * supply.lastPriceCup).round();
    _filledSupplyId = supply.id;
    await _refreshImpact();
  }

  Future<void> setQuantity(double next) async {
    final safe = next < 0.01 ? 0.01 : double.parse(next.toStringAsFixed(2));
    // Confirmar lo que se ve (4,41 por 4,4092) no cambia la compra ni su total.
    if (safe == double.parse(_quantity.toStringAsFixed(2))) return;
    _quantity = safe;
    final sup = selectedSupply;
    if (sup != null && sup.lastPriceCup > 0) {
      _totalPaidCup = (_quantity * sup.lastPriceCup).round();
    }
    _markChanged();
    await _refreshImpact();
    notifyListeners();
  }

  /// Fija cantidad y total de una compra por envases en un solo paso. La
  /// cantidad no se redondea: 355 ml son 0,355 L y no 0,36.
  Future<void> applyPackage(PackageOffer offer) async {
    final sup = selectedSupply;
    if (sup == null || !offer.isComplete) return;
    final quantity = offer.quantityIn(sup.buyUnit, selectedConversions);
    if (quantity == null) return;
    await _setPurchase(quantity, offer.totalCup);
  }

  Future<void> _setPurchase(double quantity, int totalCup) async {
    _quantity = quantity;
    _totalPaidCup = totalCup;
    _markChanged();
    await _refreshImpact();
    notifyListeners();
  }

  Future<void> stepQuantity(int direction) =>
      setQuantity(_quantity + direction * quantityStep);

  Future<bool> _advanceQueueOrStay() async {
    if (!hasNextInQueue) return false;
    _queueIndex++;
    await selectSupply(_queue[_queueIndex]);
    return true;
  }

  Future<void> setTotalPaidCup(int paid) async {
    final safe = paid < 0 ? 0 : paid;
    if (_isSaved && safe == _totalPaidCup) return;
    _totalPaidCup = safe;
    _markChanged();
    await _refreshImpact();
    notifyListeners();
  }

  Future<void> _refreshImpact() async {
    final sup = selectedSupply;
    if (sup == null) {
      _recipeImpact = null;
      return;
    }
    _recipeImpact = await _catalogRepository.getRecipeImpactForSupply(
      supplyId: sup.id,
      newUnitPriceCup: unitPriceCup,
    );
  }

  Future<void> addNewSupply({
    required String name,
    required String buyUnit,
    required int initialPriceCup,
    PackageOffer? package,
  }) async {
    final created = await runBusyFuture(
      _catalogRepository.createSupply(
        name: name,
        buyUnit: buyUnit,
        initialPriceCup: initialPriceCup,
      ),
      busyObject: 'purchase_create_supply',
    );
    _markChanged();
    await load(initialSupplyId: created.id);
    if (package != null) await applyPackage(package);
  }

  /// Guarda la compra y, en serie, pasa a la siguiente. Devuelve `null` si no
  /// había nada que guardar, como en el segundo toque de un toque doble.
  Future<({RecordedSupplyPurchase recorded, bool movedNext})?>
  savePurchase() async {
    final sup = selectedSupply;
    if (sup == null || !canSave) return null;
    // Cubre todo el recorrido: guardar, sonido, recarga y paso al siguiente.
    _isSaving = true;
    try {
      final recorded = await runBusyFuture(
        _catalogRepository.recordSupplyPurchase(
          SupplyPurchaseDraft(
            supplyId: sup.id,
            quantity: _quantity,
            unit: sup.buyUnit,
            totalPaidCup: _totalPaidCup,
            place: _place,
          ),
        ),
        busyObject: 'purchase_save',
        throwException: true,
      );
      _lastSaved = recorded;
      _plannedQuantities.remove(sup.id);
      _isSaved = true;
      var movedNext = false;
      try {
        await _notificationsRepository.playSound(BakerySound.basketBought);
        await load(initialSupplyId: sup.id);
        movedNext = await _advanceQueueOrStay();
      } catch (_) {
        // La compra ya está guardada: decir que falló haría anotarla otra vez.
      }
      _settle();
      return (recorded: recorded, movedNext: movedNext);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _settle() {
    _isSettling = true;
    unawaited(
      Future<void>.delayed(doubleTapWindow, () {
        _isSettling = false;
        notifyListeners();
      }),
    );
  }

  Future<void> undoLastPurchase() async {
    final recorded = _lastSaved;
    if (recorded == null) return;
    // Si falla, la compra sigue guardada y el botón se queda en «Listo».
    await runBusyFuture(
      _catalogRepository.undoSupplyPurchase(recorded),
      busyObject: 'purchase_undo',
      throwException: true,
    );
    _lastSaved = null;
    _markChanged();
    await _notificationsRepository.playSound(BakerySound.undoWhoosh);
    // Sin cambiar de insumo: puede estar anotando ya el siguiente.
    await load();
  }

  void close() {
    navigationService.back();
  }
}
