import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/settings/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/guide/guide.dart';
import 'package:stacked/stacked.dart';

/// Lo primero que falta para poder guardar el encargo.
enum OrderMissingField { product, price, name, day, advance }

/// ViewModel para anotar o cambiar un encargo.
class OrderEditorViewModel extends BaseViewModel with NavigatorMixin {
  OrderEditorViewModel(
    this._orderRepository,
    this._catalogRepository,
    this._settingsRepository,
    this._guide,
  );

  final OrderRepository _orderRepository;
  final CatalogRepository _catalogRepository;
  final SettingsRepository _settingsRepository;
  final GuideCoordinator _guide;

  String? _orderId;
  List<Product> _products = const [];
  List<OrderCustomer> _customers = const [];
  final List<OrderLine> _lines = [];
  String _name = '';
  String _contact = '';
  String _note = '';
  DateTime? _dueDay;
  int? _dueMinutes;
  int _advanceCup = 0;
  PaymentMethod _advanceMethod = PaymentMethod.cash;
  int _savedAdvanceCup = 0;
  bool _hasLoaded = false;
  bool _hasError = false;
  bool _hasChanges = false;
  bool _isSaving = false;

  bool get isEditing => _orderId != null;
  bool get hasLoaded => _hasLoaded;
  @override
  bool get hasError => _hasError;
  bool get hasChanges => _hasChanges;
  bool get isSaving => _isSaving;
  List<Product> get products => _products;
  List<OrderLine> get lines => _lines;
  String get name => _name;
  String get contact => _contact;
  String get note => _note;
  DateTime? get dueDay => _dueDay;
  int? get dueMinutes => _dueMinutes;
  int get advanceCup => _advanceCup;
  PaymentMethod get advanceMethod => _advanceMethod;

  /// Ya había un adelanto guardado: tocarlo lo corrige, no suma otro.
  bool get hasSavedAdvance => _savedAdvanceCup > 0;
  bool get hasExtras =>
      _advanceCup > 0 || _contact.isNotEmpty || _note.isNotEmpty;

  int get totalCup => _lines.fold(0, (sum, l) => sum + l.amountCup);
  bool get advanceTooHigh => _advanceCup > totalCup;

  OrderMissingField? get missingField {
    if (_lines.isEmpty) return OrderMissingField.product;
    if (_lines.any((l) => l.unitPriceCup <= 0)) return OrderMissingField.price;
    if (_name.trim().isEmpty) return OrderMissingField.name;
    if (_dueDay == null) return OrderMissingField.day;
    if (advanceTooHigh) return OrderMissingField.advance;
    return null;
  }

  /// Clientes de antes que se parecen a lo escrito.
  List<OrderCustomer> get suggestions {
    final query = _name.trim().toLowerCase();
    return _customers
        .where((c) {
          final name = c.name.toLowerCase();
          return name != query && name.contains(query);
        })
        .take(4)
        .toList();
  }

  Future<void> init({String? orderId}) {
    _orderId = orderId;
    return load();
  }

  Future<void> load() async {
    _hasError = false;
    try {
      await runBusyFuture(_load());
      _hasLoaded = true;
    } catch (_) {
      _hasError = true;
    }
    notifyListeners();
  }

  Future<void> _load() async {
    final stock = await _catalogRepository.getProductsWithHomeStock();
    _products = [for (final item in stock) item.product];
    _customers = await _orderRepository.getCustomers();
    final orderId = _orderId;
    if (orderId == null) {
      // Con un solo producto no hay nada que elegir.
      if (_products.length == 1 && _lines.isEmpty) _addLine(_products.single);
      return;
    }
    final order = await _orderRepository.getOrder(orderId);
    if (order == null || !order.isPending) {
      throw StateError('El encargo $orderId no se puede cambiar.');
    }
    _lines
      ..clear()
      ..addAll(order.lines);
    _name = order.customerName;
    _contact = order.contact ?? '';
    _note = order.note ?? '';
    _dueDay = order.dueDay;
    _dueMinutes = order.dueMinutes;
    _advanceCup = order.advanceCup;
    _savedAdvanceCup = order.advanceCup;
    _advanceMethod = order.advanceMethod;
  }

  void _changed() {
    _hasChanges = true;
    notifyListeners();
  }

  void _addLine(Product product) => _lines.add(
    OrderLine(
      productId: product.id,
      productName: product.name,
      units: 1,
      unitPriceCup: product.defaultPriceCup,
    ),
  );

  Future<void> createProduct() async {
    await navigationService.navigateToProductEditorView();
    await load();
  }

  void toggleProduct(Product product) {
    final before = _lines.length;
    _lines.removeWhere((l) => l.productId == product.id);
    if (_lines.length == before) _addLine(product);
    _changed();
  }

  void _replaceLine(OrderLine line, {int? units, int? unitPriceCup}) {
    final index = _lines.indexWhere((l) => l.productId == line.productId);
    if (index < 0) return;
    _lines[index] = OrderLine(
      productId: line.productId,
      productName: line.productName,
      units: units ?? line.units,
      unitPriceCup: unitPriceCup ?? line.unitPriceCup,
    );
    _changed();
  }

  void setUnits(OrderLine line, int units) => _replaceLine(line, units: units);

  void setUnitPrice(OrderLine line, int priceCup) =>
      _replaceLine(line, unitPriceCup: priceCup);

  void setName(String value) {
    _name = value;
    _changed();
  }

  void setContact(String value) {
    _contact = value;
    _changed();
  }

  void setNote(String value) {
    _note = value;
    _changed();
  }

  /// [day] solo aporta año, mes y día.
  void setDueDay(DateTime day) {
    _dueDay = DateTime.utc(day.year, day.month, day.day);
    _changed();
  }

  void setDueMinutes(int? minutes) {
    _dueMinutes = minutes;
    _changed();
  }

  void setAdvance(int cup) {
    _advanceCup = cup;
    _changed();
  }

  void setAdvanceMethod(PaymentMethod method) {
    _advanceMethod = method;
    _changed();
  }

  /// Guarda y sale. Devuelve `false` si no se pudo guardar.
  Future<bool> save() async {
    if (missingField != null || _isSaving) return false;
    _isSaving = true;
    notifyListeners();
    try {
      await _orderRepository.saveOrder(
        CustomerOrderDraft(
          id: _orderId,
          customerName: _name,
          contact: _contact,
          note: _note,
          dueDay: _dueDay!,
          dueMinutes: _dueMinutes,
          lines: _lines,
          advanceCup: _advanceCup,
          advanceMethod: _advanceMethod,
        ),
      );
    } catch (_) {
      _isSaving = false;
      notifyListeners();
      return false;
    }
    // Ya está guardado: el permiso solo decide si suena el recordatorio.
    if (!_guide.isTourActive &&
        _settingsRepository.current.notificationPermission ==
            AppNotificationPermissionState.unasked) {
      await navigationService.navigateToNotificationPermissionView(
        fromOrder: true,
        autoContinue: true,
      );
    }
    navigationService.back();
    return true;
  }

  void goBack() => navigationService.back();
}
