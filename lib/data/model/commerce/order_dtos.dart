import 'package:recetas/domain/model/commerce/models.dart';

String paymentMethodToRaw(PaymentMethod method) =>
    method == PaymentMethod.transfer ? 'transfer' : 'cash';

PaymentMethod _methodFrom(String? raw) =>
    raw == 'transfer' ? PaymentMethod.transfer : PaymentMethod.cash;

String? _textOrNull(String? raw) {
  final text = raw?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// Día de calendario como `AAAA-MM-DD`: no depende de la zona horaria ni del
/// cambio de hora, y se ordena como texto.
String _dayRaw(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).toIso8601String().split('T')[0];

class OrderLineDto {
  const OrderLineDto({
    required this.productId,
    this.productName = '',
    required this.units,
    required this.unitPriceCup,
  });

  factory OrderLineDto.fromMap(Map<String, Object?> map) => OrderLineDto(
    productId: map['product_id']! as String,
    productName: map['product_name']! as String,
    units: (map['units']! as num).toInt(),
    unitPriceCup: (map['unit_price_cup']! as num).toInt(),
  );

  factory OrderLineDto.fromDomain(OrderLine line) => OrderLineDto(
    productId: line.productId,
    units: line.units,
    unitPriceCup: line.unitPriceCup,
  );

  final String productId;
  final String productName;
  final int units;
  final int unitPriceCup;

  int get amountCup => units * unitPriceCup;

  OrderLine toDomain() => OrderLine(
    productId: productId,
    productName: productName,
    units: units,
    unitPriceCup: unitPriceCup,
  );
}

class CustomerOrderDto {
  const CustomerOrderDto({
    required this.id,
    required this.customerName,
    this.contact,
    this.note,
    required this.dueDayRaw,
    this.dueMinutes,
    required this.statusRaw,
    required this.lines,
    required this.advanceCup,
    this.advanceMethodRaw,
    this.advanceReceivedAtMs,
    required this.advanceKept,
    this.closedAtMs,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  factory CustomerOrderDto.fromMap(
    Map<String, Object?> map,
    List<OrderLineDto> lines,
  ) => CustomerOrderDto(
    id: map['id']! as String,
    customerName: map['customer_name']! as String,
    contact: map['contact'] as String?,
    note: map['note'] as String?,
    dueDayRaw: map['due_day']! as String,
    dueMinutes: (map['due_minutes'] as num?)?.toInt(),
    statusRaw: map['status']! as String,
    lines: lines,
    advanceCup: (map['advance_cup']! as num).toInt(),
    advanceMethodRaw: map['advance_method'] as String?,
    advanceReceivedAtMs: (map['advance_received_at'] as num?)?.toInt(),
    advanceKept: map['advance_kept'] == 1,
    closedAtMs: (map['closed_at'] as num?)?.toInt(),
    createdAtMs: (map['created_at']! as num).toInt(),
    updatedAtMs: (map['updated_at']! as num).toInt(),
  );

  final String id;
  final String customerName;
  final String? contact;
  final String? note;
  final String dueDayRaw;
  final int? dueMinutes;
  final String statusRaw;
  final List<OrderLineDto> lines;
  final int advanceCup;
  final String? advanceMethodRaw;
  final int? advanceReceivedAtMs;
  final bool advanceKept;
  final int? closedAtMs;
  final int createdAtMs;
  final int updatedAtMs;

  static DateTime? _dateFrom(int? ms) =>
      ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);

  CustomerOrder toDomain() => CustomerOrder(
    id: id,
    customerName: customerName,
    contact: contact,
    note: note,
    dueDay: DateTime.parse('${dueDayRaw}T00:00:00Z'),
    dueMinutes: dueMinutes,
    status: OrderStatus.values.byName(statusRaw),
    lines: lines.map((l) => l.toDomain()).toList(),
    advanceCup: advanceCup,
    advanceMethod: _methodFrom(advanceMethodRaw),
    advanceReceivedAt: _dateFrom(advanceReceivedAtMs),
    advanceKept: advanceKept,
    closedAt: _dateFrom(closedAtMs),
    createdAt: _dateFrom(createdAtMs)!,
    updatedAt: _dateFrom(updatedAtMs)!,
  );
}

class CustomerOrderDraftDto {
  const CustomerOrderDraftDto({
    this.id,
    required this.customerName,
    this.contact,
    this.note,
    required this.dueDayRaw,
    this.dueMinutes,
    required this.lines,
    required this.advanceCup,
    required this.advanceMethodRaw,
  });

  factory CustomerOrderDraftDto.fromDomain(CustomerOrderDraft draft) =>
      CustomerOrderDraftDto(
        id: draft.id,
        customerName: draft.customerName.trim(),
        contact: _textOrNull(draft.contact),
        note: _textOrNull(draft.note),
        dueDayRaw: _dayRaw(draft.dueDay),
        dueMinutes: draft.dueMinutes,
        lines: draft.lines.map(OrderLineDto.fromDomain).toList(),
        advanceCup: draft.advanceCup,
        advanceMethodRaw: paymentMethodToRaw(draft.advanceMethod),
      );

  final String? id;
  final String customerName;
  final String? contact;
  final String? note;
  final String dueDayRaw;
  final int? dueMinutes;
  final List<OrderLineDto> lines;
  final int advanceCup;
  final String advanceMethodRaw;

  int get totalCup => lines.fold(0, (sum, l) => sum + l.amountCup);
}

class OrderCustomerDto {
  const OrderCustomerDto({required this.name, this.contact});

  final String name;
  final String? contact;

  OrderCustomer toDomain() => OrderCustomer(name: name, contact: contact);
}

/// Qué pasó con el adelanto de un encargo.
enum OrderMoneyKind {
  /// Entró al bolsillo; todavía no es ganancia.
  received,

  /// Se entregó: la venta ya trae el precio completo, así que se descuenta lo
  /// que había entrado antes.
  applied,

  /// Se canceló y se devolvió.
  returned,

  /// Se canceló y no se devolvió: pasa a ser ganancia.
  kept,
}

/// Movimiento del adelanto de un encargo en su día.
class OrderMoneyMoveDto {
  const OrderMoneyMoveDto({
    required this.orderId,
    required this.customerName,
    required this.kind,
    required this.advanceCup,
    required this.methodRaw,
    required this.atMs,
  });

  factory OrderMoneyMoveDto.fromMap(Map<String, Object?> map) =>
      OrderMoneyMoveDto(
        orderId: map['id']! as String,
        customerName: map['customer_name']! as String,
        kind: OrderMoneyKind.values.byName(map['kind']! as String),
        advanceCup: (map['advance_cup']! as num).toInt(),
        methodRaw: map['advance_method'] as String?,
        atMs: (map['at']! as num).toInt(),
      );

  final String orderId;
  final String customerName;
  final OrderMoneyKind kind;
  final int advanceCup;
  final String? methodRaw;
  final int atMs;

  /// Lo que cambia el bolsillo ese día.
  int get cashCup => switch (kind) {
    OrderMoneyKind.received => advanceCup,
    OrderMoneyKind.applied || OrderMoneyKind.returned => -advanceCup,
    OrderMoneyKind.kept => 0,
  };

  /// Lo que cambia la ganancia ese día, aparte de las ventas.
  int get earnedCup => kind == OrderMoneyKind.kept ? advanceCup : 0;
}
