import 'package:recetas/data/model/commerce/models.dart';

/// Contrato de acceso a datos SQLite para encargos de clientes.
abstract class OrderDt {
  /// Por entregar, del más próximo al más lejano.
  Future<List<CustomerOrderDto>> fetchPendingOrders();

  /// Entregados y cancelados, los más recientes primero.
  Future<List<CustomerOrderDto>> fetchFinishedOrders({required int limit});

  Future<CustomerOrderDto?> fetchOrder(String orderId);

  /// Unidades en casa por producto.
  Future<Map<String, int>> fetchHomeStock();

  /// Unidades por producto de las tandas en el horno o sin revisar.
  Future<Map<String, int>> fetchUnitsInProgress();

  Future<List<OrderCustomerDto>> fetchCustomers();

  /// Guarda un encargo nuevo o cambia uno por entregar. Devuelve su id.
  Future<String> saveOrder(CustomerOrderDraftDto draft);

  /// Crea la venta y cierra el encargo a la vez. Lanza [OrderStockException] si
  /// no hay unidades suficientes en casa.
  Future<void> deliverOrder(String orderId, {required String paymentMethodRaw});

  Future<void> cancelOrder(String orderId, {required bool keepAdvance});

  /// Vuelve a poner por entregar un encargo entregado (borra su venta) o
  /// cancelado.
  Future<void> reopenOrder(String orderId);
}
