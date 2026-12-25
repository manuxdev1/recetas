import 'dart:math';

import 'package:recetas/domain/model/commerce/order_models.dart';

/// Cómo queda cubierto un producto de un encargo con lo que hay en casa.
class OrderLineCoverage {
  const OrderLineCoverage({
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.needed,
    required this.atHome,
    required this.promisedBefore,
    required this.toBake,
  });

  final String orderId;
  final String productId;
  final String productName;
  final int needed;

  /// Todo lo que hay en casa, también lo prometido a otros.
  final int atHome;

  /// Lo que hay en casa pero ya es de encargos que se entregan antes.
  final int promisedBefore;
  final int toBake;
}

/// Unidades por hornear de un producto y para cuándo hacen falta las primeras.
class BakeNeed {
  const BakeNeed({
    required this.productId,
    required this.productName,
    required this.units,
    required this.earliestDueAt,
  });

  final String productId;
  final String productName;
  final int units;
  final DateTime earliestDueAt;
}

/// Reparte lo que hay en casa entre los encargos por entregar, del más próximo
/// al más lejano, y dice cuánto falta hornear.
class OrderNeeds {
  const OrderNeeds._(this.lines, this.toBake);

  factory OrderNeeds.calculate({
    required List<CustomerOrder> orders,
    required Map<String, int> stockAtHome,
  }) {
    final pending = orders.where((o) => o.isPending).toList()
      ..sort((a, b) {
        for (final order in [
          a.dueAt.compareTo(b.dueAt),
          a.createdAt.compareTo(b.createdAt),
        ]) {
          if (order != 0) return order;
        }
        return a.id.compareTo(b.id);
      });

    final promised = <String, int>{};
    final lines = <OrderLineCoverage>[];
    final needs = <String, BakeNeed>{};
    for (final order in pending) {
      for (final line in order.lines) {
        final atHome = max(0, stockAtHome[line.productId] ?? 0);
        final before = min(atHome, promised[line.productId] ?? 0);
        final missing = max(0, line.units - (atHome - before));
        promised[line.productId] = (promised[line.productId] ?? 0) + line.units;
        lines.add(
          OrderLineCoverage(
            orderId: order.id,
            productId: line.productId,
            productName: line.productName,
            needed: line.units,
            atHome: atHome,
            promisedBefore: before,
            toBake: missing,
          ),
        );
        if (missing > 0) {
          final previous = needs[line.productId];
          needs[line.productId] = BakeNeed(
            productId: line.productId,
            productName: line.productName,
            units: (previous?.units ?? 0) + missing,
            earliestDueAt: previous?.earliestDueAt ?? order.dueAt,
          );
        }
      }
    }
    return OrderNeeds._(lines, needs.values.toList());
  }

  /// En orden de entrega.
  final List<OrderLineCoverage> lines;

  /// Un elemento por producto, primero el que hace falta antes.
  final List<BakeNeed> toBake;

  List<OrderLineCoverage> forOrder(String orderId) =>
      lines.where((l) => l.orderId == orderId).toList();

  /// Unidades de [productId] que están en casa y ya son de algún encargo.
  int promisedAtHome(String productId) => lines
      .where((l) => l.productId == productId)
      .fold(0, (sum, l) => sum + l.needed - l.toBake);
}
