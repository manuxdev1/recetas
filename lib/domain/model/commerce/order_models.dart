import 'package:recetas/domain/model/commerce/sale_models.dart';

/// Estado guardado de un encargo. «Atrasado» no se guarda: se calcula.
enum OrderStatus { pending, delivered, cancelled }

/// Grupo de la lista de encargos por entregar.
enum OrderDueGroup { overdue, today, tomorrow, later }

/// Producto pedido en un encargo, al precio que se acordó.
class OrderLine {
  const OrderLine({
    required this.productId,
    this.productName = '',
    required this.units,
    required this.unitPriceCup,
  });

  final String productId;
  final String productName;
  final int units;
  final int unitPriceCup;

  int get amountCup => units * unitPriceCup;
}

/// Encargo de un cliente para una fecha.
class CustomerOrder {
  const CustomerOrder({
    required this.id,
    required this.customerName,
    this.contact,
    this.note,
    required this.dueDay,
    this.dueMinutes,
    required this.status,
    required this.lines,
    this.advanceCup = 0,
    this.advanceMethod = PaymentMethod.cash,
    this.advanceReceivedAt,
    this.advanceKept = false,
    this.closedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Hora de los recordatorios: la tarde anterior o, si se anotó después, esa
  /// misma mañana.
  static const int _eveningHour = 18;
  static const int _morningHour = 8;

  final String id;
  final String customerName;
  final String? contact;
  final String? note;

  /// Día de entrega, siempre en UTC y sin hora: en Cuba el reloj se adelanta a
  /// medianoche y ese día no existe `DateTime(año, mes, día)` a las 0:00.
  final DateTime dueDay;

  /// Minutos desde medianoche; `null` si no se acordó una hora.
  final int? dueMinutes;
  final OrderStatus status;
  final List<OrderLine> lines;
  final int advanceCup;
  final PaymentMethod advanceMethod;
  final DateTime? advanceReceivedAt;

  /// Solo si se canceló: el adelanto no se devolvió.
  final bool advanceKept;

  /// Cuándo se entregó o se canceló.
  final DateTime? closedAt;
  final DateTime createdAt;

  /// Cuándo se anotó o se cambió por última vez.
  final DateTime updatedAt;

  static const String _saleGroupPrefix = 'sg_order_';

  /// Grupo de la venta que se crea al entregar el encargo [orderId].
  static String saleGroupIdOf(String orderId) => '$_saleGroupPrefix$orderId';

  /// Encargo del que salió una venta, o `null` si es una venta normal.
  static String? idFromSaleGroup(String? saleGroupId) =>
      saleGroupId != null && saleGroupId.startsWith(_saleGroupPrefix)
      ? saleGroupId.substring(_saleGroupPrefix.length)
      : null;

  bool get isPending => status == OrderStatus.pending;

  int get totalUnits => lines.fold(0, (sum, l) => sum + l.units);

  int get totalCup => lines.fold(0, (sum, l) => sum + l.amountCup);

  /// Lo que falta por cobrar al entregar.
  int get remainingCup => totalCup - advanceCup;

  DateTime _onDueDay(int hour, [int minute = 0]) =>
      DateTime(dueDay.year, dueDay.month, dueDay.day, hour, minute);

  /// Momento límite de la entrega; sin hora acordada vale todo el día.
  DateTime get dueAt => dueMinutes == null
      ? _onDueDay(23, 59)
      : _onDueDay(dueMinutes! ~/ 60, dueMinutes! % 60);

  bool isOverdue(DateTime now) => isPending && now.isAfter(dueAt);

  /// Días de calendario que faltan; negativo si ya pasó.
  int daysLeft(DateTime now) =>
      dueDay.difference(DateTime.utc(now.year, now.month, now.day)).inDays;

  OrderDueGroup dueGroup(DateTime now) {
    if (isOverdue(now)) return OrderDueGroup.overdue;
    return switch (daysLeft(now)) {
      0 => OrderDueGroup.today,
      1 => OrderDueGroup.tomorrow,
      _ => OrderDueGroup.later,
    };
  }

  /// Cuándo recordarlo, o `null` si se anotó cuando ya no daba tiempo. Depende
  /// de [updatedAt] y no de la hora actual para que haya un solo recordatorio
  /// por mucho que se vuelva a calcular.
  DateTime? get reminderAt {
    if (!isPending) return null;
    final evening = DateTime(
      dueDay.year,
      dueDay.month,
      dueDay.day - 1,
      _eveningHour,
    );
    if (updatedAt.isBefore(evening)) return evening;
    final morning = _onDueDay(_morningHour);
    return updatedAt.isBefore(morning) && morning.isBefore(dueAt)
        ? morning
        : null;
  }
}

/// Datos para anotar un encargo o cambiar uno por entregar ([id] no nulo).
class CustomerOrderDraft {
  const CustomerOrderDraft({
    this.id,
    required this.customerName,
    this.contact,
    this.note,
    required this.dueDay,
    this.dueMinutes,
    required this.lines,
    this.advanceCup = 0,
    this.advanceMethod = PaymentMethod.cash,
  });

  final String? id;
  final String customerName;
  final String? contact;
  final String? note;
  final DateTime dueDay;
  final int? dueMinutes;
  final List<OrderLine> lines;
  final int advanceCup;
  final PaymentMethod advanceMethod;
}

/// Cliente de un encargo anterior, para no escribirlo otra vez.
class OrderCustomer {
  const OrderCustomer({required this.name, this.contact});

  final String name;
  final String? contact;
}

/// Unidades que faltan en casa para entregar un encargo.
class OrderShortage {
  const OrderShortage({
    required this.productId,
    required this.productName,
    required this.missing,
  });

  final String productId;
  final String productName;
  final int missing;
}

/// No se entregó: faltan unidades de tandas terminadas en casa.
class OrderStockException implements Exception {
  const OrderStockException(this.shortages);

  final List<OrderShortage> shortages;
}
