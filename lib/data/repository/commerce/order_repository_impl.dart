import 'package:recetas/data/datasource/commerce/datasources.dart';
import 'package:recetas/data/model/commerce/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';

/// Implementación de [OrderRepository]; avisa los cambios por
/// [CommerceRepository] para que Inicio, Ventas y Reportes se actualicen.
class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._datasource, this._commerce);

  final OrderDt _datasource;
  final CommerceRepository _commerce;

  @override
  Stream<void> get watchChanges => _commerce.watchChanges;

  @override
  Future<List<CustomerOrder>> getPendingOrders() async {
    final dtos = await _datasource.fetchPendingOrders();
    return dtos.map((e) => e.toDomain()).toList();
  }

  @override
  Future<List<CustomerOrder>> getFinishedOrders({int limit = 30}) async {
    final dtos = await _datasource.fetchFinishedOrders(limit: limit);
    return dtos.map((e) => e.toDomain()).toList();
  }

  @override
  Future<CustomerOrder?> getOrder(String orderId) async =>
      (await _datasource.fetchOrder(orderId))?.toDomain();

  @override
  Future<OrderNeeds> getNeeds({Map<String, int> alsoCovered = const {}}) async {
    final inProgress = await _datasource.fetchUnitsInProgress();
    return OrderNeeds.calculate(
      orders: await getPendingOrders(),
      stockAtHome: await _datasource.fetchHomeStock(),
      inProgress: {
        ...inProgress,
        for (final MapEntry(:key, :value) in alsoCovered.entries)
          key: (inProgress[key] ?? 0) + value,
      },
    );
  }

  @override
  Future<List<OrderCustomer>> getCustomers() async {
    final dtos = await _datasource.fetchCustomers();
    return dtos.map((e) => e.toDomain()).toList();
  }

  @override
  Future<String> saveOrder(CustomerOrderDraft draft) async {
    final id = await _datasource.saveOrder(
      CustomerOrderDraftDto.fromDomain(draft),
    );
    _commerce.notifyChanged();
    return id;
  }

  @override
  Future<void> deliverOrder(
    String orderId, {
    PaymentMethod paymentMethod = PaymentMethod.cash,
  }) async {
    await _datasource.deliverOrder(
      orderId,
      paymentMethodRaw: paymentMethodToRaw(paymentMethod),
    );
    _commerce.notifyChanged();
  }

  @override
  Future<void> cancelOrder(String orderId, {required bool keepAdvance}) async {
    await _datasource.cancelOrder(orderId, keepAdvance: keepAdvance);
    _commerce.notifyChanged();
  }

  @override
  Future<void> reopenOrder(String orderId) async {
    await _datasource.reopenOrder(orderId);
    _commerce.notifyChanged();
  }
}
