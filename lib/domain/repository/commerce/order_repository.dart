import 'package:recetas/domain/model/commerce/models.dart';

/// Contrato de dominio para los encargos de clientes.
abstract class OrderRepository {
  /// La misma señal de ventas, entregas y cuadres: un encargo mueve dinero y
  /// unidades, y borrar su venta lo cambia a él.
  Stream<void> get watchChanges;

  /// Por entregar, del más próximo al más lejano.
  Future<List<CustomerOrder>> getPendingOrders();

  /// Entregados y cancelados, los más recientes primero.
  Future<List<CustomerOrder>> getFinishedOrders({int limit = 30});

  Future<CustomerOrder?> getOrder(String orderId);

  /// Qué falta hornear para los encargos por entregar, contando las tandas en el
  /// horno o sin revisar. [alsoCovered] son otras unidades por producto que
  /// todavía no están en casa, pero estarán.
  Future<OrderNeeds> getNeeds({Map<String, int> alsoCovered = const {}});

  Future<List<OrderCustomer>> getCustomers();

  /// Guarda un encargo nuevo o cambia uno por entregar. Devuelve su id.
  Future<String> saveOrder(CustomerOrderDraft draft);

  /// Lo entrega como una venta y cobra lo que falta. Lanza
  /// [OrderStockException] si no hay unidades suficientes en casa.
  Future<void> deliverOrder(
    String orderId, {
    PaymentMethod paymentMethod = PaymentMethod.cash,
  });

  Future<void> cancelOrder(String orderId, {required bool keepAdvance});

  /// Deshace una entrega o una cancelación.
  Future<void> reopenOrder(String orderId);
}
