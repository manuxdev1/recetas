import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/commerce/models.dart';

CustomerOrder _order(
  String id,
  DateTime day,
  Map<String, int> units, {
  int? minutes,
  DateTime? updatedAt,
  OrderStatus status = OrderStatus.pending,
}) => CustomerOrder(
  id: id,
  customerName: id,
  dueDay: day,
  dueMinutes: minutes,
  status: status,
  lines: [
    for (final MapEntry(:key, :value) in units.entries)
      OrderLine(
        productId: key,
        productName: key,
        units: value,
        unitPriceCup: 10,
      ),
  ],
  createdAt: updatedAt ?? DateTime(2026),
  updatedAt: updatedAt ?? DateTime(2026),
);

void main() {
  final monday = DateTime.utc(2026, 12, 28);
  final tuesday = DateTime.utc(2026, 12, 29);

  group('lo que falta hornear', () {
    test('sin encargos no falta nada', () {
      final needs = OrderNeeds.calculate(orders: [], stockAtHome: {'pan': 5});
      expect(needs.lines, isEmpty);
      expect(needs.toBake, isEmpty);
      expect(needs.promisedAtHome('pan'), 0);
    });

    test('lo de casa va primero a lo que se entrega antes', () {
      final needs = OrderNeeds.calculate(
        orders: [
          _order('martes', tuesday, {'pan': 30, 'panque': 2}),
          _order('lunes tarde', monday, {'pan': 20}, minutes: 15 * 60),
          _order('lunes temprano', monday, {'pan': 10}, minutes: 9 * 60),
          _order('entregado', monday, {
            'pan': 99,
          }, status: OrderStatus.delivered),
          _order('cancelado', monday, {
            'pan': 99,
          }, status: OrderStatus.cancelled),
        ],
        stockAtHome: {'pan': 35},
      );
      expect(
        [
          for (final l in needs.lines)
            (l.orderId, l.productId, l.atHome, l.promisedBefore, l.toBake),
        ],
        [
          ('lunes temprano', 'pan', 35, 0, 0),
          ('lunes tarde', 'pan', 35, 10, 0),
          ('martes', 'pan', 35, 30, 25),
          ('martes', 'panque', 0, 0, 2),
        ],
      );
      expect(
        [for (final n in needs.toBake) (n.productId, n.units, n.earliestDueAt)],
        [
          ('pan', 25, DateTime(2026, 12, 29, 23, 59)),
          ('panque', 2, DateTime(2026, 12, 29, 23, 59)),
        ],
      );
      expect(needs.promisedAtHome('pan'), 35);
      expect(needs.promisedAtHome('panque'), 0);
      expect(needs.forOrder('martes').length, 2);
    });

    test('la fecha es la del primer encargo que se queda corto', () {
      final needs = OrderNeeds.calculate(
        orders: [
          _order('a', monday, {'pan': 5}),
          _order('b', tuesday, {'pan': 5}),
          _order('c', DateTime.utc(2027), {'pan': 5}),
        ],
        stockAtHome: {'pan': 7},
      );
      expect(needs.toBake.single.units, 8);
      expect(needs.toBake.single.earliestDueAt, DateTime(2026, 12, 29, 23, 59));
      expect(needs.lines.fold(0, (s, l) => s + l.toBake), 8);
      // Lo prometido nunca supera lo que hay.
      expect(needs.lines.last.promisedBefore, 7);
    });

    test('lo que está en el horno cubre, pero no cuenta como en casa', () {
      final needs = OrderNeeds.calculate(
        orders: [
          _order('a', monday, {'pan': 10}),
          _order('b', tuesday, {'pan': 20}),
          _order('c', DateTime.utc(2027), {'pan': 20}),
        ],
        stockAtHome: {'pan': 12},
        inProgress: {'pan': 25, 'otro': 9},
      );
      expect(
        [
          for (final l in needs.lines)
            (l.orderId, l.missingAtHome, l.inProgress, l.toBake),
        ],
        [('a', 0, 0, 0), ('b', 18, 18, 0), ('c', 20, 7, 13)],
      );
      expect(needs.toBake.single.units, 13);
      expect(needs.toBake.single.earliestDueAt.year, 2027);
      expect(needs.promisedAtHome('pan'), 12, reason: 'solo lo que ya salió');
    });
  });

  group('para cuándo', () {
    test('atrasado, hoy, mañana y después', () {
      final noon = DateTime(2026, 12, 28, 12);
      OrderDueGroup group(DateTime day, [int? minutes]) =>
          _order('x', day, {'pan': 1}, minutes: minutes).dueGroup(noon);
      expect(group(DateTime.utc(2026, 12, 27)), OrderDueGroup.overdue);
      expect(group(monday, 11 * 60), OrderDueGroup.overdue);
      expect(group(monday, 13 * 60), OrderDueGroup.today);
      expect(group(monday), OrderDueGroup.today);
      expect(group(tuesday), OrderDueGroup.tomorrow);
      expect(group(DateTime.utc(2026, 12, 30)), OrderDueGroup.later);
      expect(
        _order('x', DateTime.utc(2026), {
          'pan': 1,
        }, status: OrderStatus.delivered).isOverdue(noon),
        isFalse,
      );
    });

    test('un solo recordatorio: la tarde antes o esa mañana', () {
      DateTime? reminder(DateTime updatedAt, [int? minutes]) => _order(
        'x',
        tuesday,
        {'pan': 1},
        minutes: minutes,
        updatedAt: updatedAt,
      ).reminderAt;
      expect(reminder(DateTime(2026, 12, 20)), DateTime(2026, 12, 28, 18));
      expect(reminder(DateTime(2026, 12, 28, 19)), DateTime(2026, 12, 29, 8));
      expect(reminder(DateTime(2026, 12, 29, 9)), isNull);
      // Para las 7:00 un aviso a las 8:00 ya no sirve.
      expect(reminder(DateTime(2026, 12, 28, 19), 7 * 60), isNull);
      expect(
        _order('x', tuesday, {
          'pan': 1,
        }, status: OrderStatus.cancelled).reminderAt,
        isNull,
      );
    });
  });
}
