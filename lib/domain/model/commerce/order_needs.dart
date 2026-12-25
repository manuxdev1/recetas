import 'dart:math';

import 'package:recetas/domain/model/commerce/order_models.dart';

/// Cómo queda cubierto un producto de un encargo con lo que hay en casa y con las
/// tandas en curso.
class OrderLineCoverage {
  const OrderLineCoverage({
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.needed,
    required this.atHome,
    required this.promisedBefore,
    required this.missingAtHome,
    this.inProgress = 0,
  });

  final String orderId;
  final String productId;
  final String productName;
  final int needed;

  /// Todo lo que hay en casa, también lo prometido a otros.
  final int atHome;

  /// Lo que hay en casa pero ya es de encargos que se entregan antes.
  final int promisedBefore;

  /// Lo que falta en casa sin tocar lo de otros encargos: ya se está haciendo o
  /// hay que hornearlo.
  final int missingAtHome;

  /// Parte de [missingAtHome] que saldrá de tandas en curso. Todavía no se puede
  /// entregar.
  final int inProgress;

  /// Lo que no cubre nada y hay que hornear.
  int get toBake => missingAtHome - inProgress;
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

/// Reparte lo que hay en casa, y después lo que está en curso, entre los encargos
/// por entregar, del más próximo al más lejano, y dice cuánto falta hornear.
class OrderNeeds {
  const OrderNeeds._(this.lines, this.toBake);

  factory OrderNeeds.calculate({
    required List<CustomerOrder> orders,
    required Map<String, int> stockAtHome,
    Map<String, int> inProgress = const {},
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
    final pool = {...inProgress};
    final lines = <OrderLineCoverage>[];
    final needs = <String, BakeNeed>{};
    for (final order in pending) {
      for (final line in order.lines) {
        final atHome = max(0, stockAtHome[line.productId] ?? 0);
        final before = min(atHome, promised[line.productId] ?? 0);
        final missing = max(0, line.units - (atHome - before));
        promised[line.productId] = (promised[line.productId] ?? 0) + line.units;
        final coming = min(missing, pool[line.productId] ?? 0);
        if (coming > 0) pool[line.productId] = pool[line.productId]! - coming;
        final toBake = missing - coming;
        lines.add(
          OrderLineCoverage(
            orderId: order.id,
            productId: line.productId,
            productName: line.productName,
            needed: line.units,
            atHome: atHome,
            promisedBefore: before,
            missingAtHome: missing,
            inProgress: coming,
          ),
        );
        if (toBake > 0) {
          final previous = needs[line.productId];
          needs[line.productId] = BakeNeed(
            productId: line.productId,
            productName: line.productName,
            units: (previous?.units ?? 0) + toBake,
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
      .fold(0, (sum, l) => sum + l.needed - l.missingAtHome);
}
