import 'dart:math';

import 'package:recetas/domain/model/batch/bake_plan.dart';
import 'package:recetas/domain/model/batch/bake_plan_shopping.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';

/// Lo que queda sin vender de una tanda terminada, en casa o en los lugares.
/// Negativo si de esa tanda se vendió de más.
class BakedLot {
  const BakedLot({required this.units, required this.madeAt, this.lastSoldAt});

  final int units;
  final DateTime madeAt;

  /// Cuándo se fue la última unidad; si no queda ninguna, desde ahí ya no había
  /// qué vender.
  final DateTime? lastSoldAt;
}

/// Unidades vendidas en casa o cuadradas en un lugar.
typedef ProductSale = ({int units, DateTime at});

/// Qué ha pasado con un producto: lo que queda de cada tanda, lo que se vendió
/// (sin los encargos) y lo que se está haciendo.
class ProductMovement {
  const ProductMovement({
    this.lots = const [],
    this.sales = const [],
    this.unitsInProgress = 0,
  });

  final List<BakedLot> lots;
  final List<ProductSale> sales;
  final int unitsInProgress;
}

/// Un producto sobre el que aconsejar, con su mejor versión.
class BakeCandidate {
  const BakeCandidate({
    required this.stock,
    required this.movement,
    this.version,
    this.ingredients = const [],
    this.plannedUnits = 0,
  });

  final ProductWithStock stock;
  final ProductMovement movement;

  /// `null` si todavía no tiene receta.
  final VersionPricingOption? version;
  final List<RecipeIngredient> ingredients;

  /// Lo que ya está en «Voy a hornear».
  final int plannedUnits;
}

/// Por qué conviene hornear algo. Solo datos: el texto se arma en la pantalla.
sealed class BakeReason {
  const BakeReason();
}

/// Falta para los encargos; [dueAt] es el primero que se queda corto.
class OrdersReason extends BakeReason {
  const OrdersReason({required this.units, required this.dueAt});

  final int units;
  final DateTime dueAt;
}

/// Se vende y ya no queda ninguno para vender.
class SoldOutReason extends BakeReason {
  const SoldOutReason({
    required this.soldUnits,
    required this.days,
    required this.expiredUnits,
    required this.shelfLifeDays,
  });

  final int soldUnits;

  /// Días en que tuvo algo que vender, de las últimas dos semanas.
  final int days;

  /// Siguen por ahí, pero ya pasaron los días que duran.
  final int expiredUnits;
  final int shelfLifeDays;
}

/// Al ritmo de estos días se acaba en [daysLeft]: 0 es hoy y 1 es mañana.
class RunningOutReason extends BakeReason {
  const RunningOutReason({
    required this.soldUnits,
    required this.days,
    required this.unitsLeft,
    required this.unitsComing,
    required this.daysLeft,
  });

  final int soldUnits;
  final int days;

  /// En casa y en los lugares, sin lo que ya es de encargos.
  final int unitsLeft;

  /// Del horno, por revisar o en el plan, también sin lo de los encargos.
  final int unitsComing;
  final int daysLeft;
}

/// Por qué todavía no conviene hacer más de un producto.
sealed class BakeHold {
  const BakeHold({required this.productId, required this.productName});

  final String productId;
  final String productName;
}

/// Quedan más de las que vende en un día y están en su último día o ya pasaron.
class OldStockHold extends BakeHold {
  const OldStockHold({
    required super.productId,
    required super.productName,
    required this.units,
    required this.ageDays,
    required this.shelfLifeDays,
  });

  final int units;

  /// Días de la más nueva de esas unidades: todas tienen al menos estos.
  final int ageDays;
  final int shelfLifeDays;
}

/// Se vende tan poco que ni media tanda se iría a tiempo.
class SlowSalesHold extends BakeHold {
  const SlowSalesHold({
    required super.productId,
    required super.productName,
    required this.soldUnits,
    required this.days,
  });

  final int soldUnits;
  final int days;
}

/// Qué le falta anotar para poder aconsejarlo.
enum BakeAdviceGap {
  /// Ningún producto tiene receta.
  recipes,

  /// No hay ventas en las últimas dos semanas.
  sales,

  /// Las ventas son de un solo día: no se sabe a qué ritmo se acaba.
  days,
}

/// Algo que conviene hornear hoy.
class BakeAdviceItem {
  const BakeAdviceItem({
    required this.productId,
    required this.productName,
    required this.reasons,
    required this.hasPrice,
    this.version,
    this.batches = const [],
    this.shopping = const BakePlanShopping([]),
    this.bakeNow,
    this.leavesPlanShort = false,
    this.profitCup,
  });

  final String productId;
  final String productName;

  /// Una o dos, la más importante primero.
  final List<BakeReason> reasons;

  /// La mejor versión; `null` si el producto todavía no tiene receta.
  final VersionPricingOption? version;

  /// Horneadas en los tamaños de [BakeScale.options], la más grande primero.
  final List<double> batches;

  /// Lo que piden [batches] contra lo que hay en casa ahora.
  final BakePlanShopping shopping;

  /// Lo más grande de la primera horneada que alcanza con lo que hay en casa;
  /// `null` si no alcanza ni para media tanda o no se sabe.
  final double? bakeNow;

  /// Hay para hacerlo, pero usa insumos que el plan también necesita.
  final bool leavesPlanShort;
  final bool hasPrice;

  /// Lo que deja una tanda sencilla al costo y al precio de hoy; `null` si falta
  /// algún precio o medida y la cuenta saldría mal.
  final int? profitCup;

  bool get isReady => shopping.isReady;

  bool get losesMoney => (profitCup ?? 0) < 0;

  List<String> get unpricedSupplies => [
    for (final supply in shopping.supplies)
      if (supply.unitPriceCup <= 0) supply.supplyName,
  ];

  double get totalMultiplier => batches.fold(0, (sum, b) => sum + b);

  int get units => batches.fold(
    0,
    (sum, b) => sum + BakeScale.unitsFor(version!.expectedYield, b),
  );

  List<BakePlanItemDraft> toDrafts() => [
    if (version case final version?)
      for (final multiplier in batches)
        BakePlanItemDraft(versionId: version.versionId, multiplier: multiplier),
  ];
}

/// Respuesta a «¿Qué horneo hoy?» con lo que la app ya sabe. Es un consejo:
/// nunca hace nada solo.
class BakeAdvice {
  const BakeAdvice({
    this.suggestions = const [],
    this.holds = const [],
    this.gap,
    this.plannedCount = 0,
  });

  /// El orden es: encargos por fecha, lo que se acaba antes, lo que se puede
  /// hacer con lo que hay y, entre iguales, lo que más deja.
  factory BakeAdvice.calculate({
    required DateTime now,
    required List<BakeCandidate> candidates,
    required List<CustomerOrder> orders,
    required List<PlannedRecipe> planned,
    required List<Supply> supplies,
    Map<String, Map<String, double>> conversions = const {},
  }) {
    BakePlanShopping shop(List<PlannedRecipe> recipes) =>
        BakePlanShopping.calculate(
          recipes: recipes,
          supplies: supplies,
          conversions: conversions,
        );

    final analyses = [
      for (final candidate in candidates) _Analysis(candidate, orders, now),
    ];
    final suggestions = [
      for (final analysis in analyses)
        if (analysis.reasons.isNotEmpty) analysis.toItem(planned, shop),
    ]..sort(_byImportance);

    final BakeAdviceGap? gap;
    // Con algo en el plan ya hay respuesta: hacer eso.
    if (suggestions.isNotEmpty || planned.isNotEmpty) {
      gap = null;
    } else if (candidates.every((c) => c.version == null)) {
      gap = BakeAdviceGap.recipes;
    } else {
      final selling = analyses.where((a) => a.soldUnits > 0);
      gap = selling.isEmpty
          ? BakeAdviceGap.sales
          : selling.every((a) => a.needsMoreDays)
          ? BakeAdviceGap.days
          : null;
    }

    return BakeAdvice(
      suggestions: suggestions.take(maxShown).toList(),
      holds: [for (final a in analyses) ?a.hold].take(maxShown).toList(),
      gap: gap,
      plannedCount: planned.length,
    );
  }

  static const int maxShown = 3;

  /// Dos semanas: cubre dos veces cada día de la semana sin arrastrar lo que
  /// vendía hace un mes.
  static const Duration salesWindow = Duration(days: 14);

  final List<BakeAdviceItem> suggestions;

  /// De lo que no conviene hacer más por ahora.
  final List<BakeHold> holds;

  /// Solo si no hay nada que sugerir ni en el plan, y es porque faltan datos.
  final BakeAdviceGap? gap;

  /// Lo que ya está en «Voy a hornear»: no se vuelve a sugerir, pero falta
  /// hacerlo.
  final int plannedCount;

  static int _byImportance(BakeAdviceItem a, BakeAdviceItem b) {
    for (final order in [
      _dueAt(a).compareTo(_dueAt(b)),
      _daysLeft(a).compareTo(_daysLeft(b)),
      (a.isReady ? 0 : 1).compareTo(b.isReady ? 0 : 1),
      // Sin cuenta fiable va después de lo que deja y antes de lo que pierde.
      (b.profitCup ?? 0).compareTo(a.profitCup ?? 0),
    ]) {
      if (order != 0) return order;
    }
    return a.productName.compareTo(b.productName);
  }

  static final DateTime _never = DateTime(9999);

  static DateTime _dueAt(BakeAdviceItem item) =>
      item.reasons.whereType<OrdersReason>().firstOrNull?.dueAt ?? _never;

  static int _daysLeft(BakeAdviceItem item) => item.reasons
      .map(
        (reason) => switch (reason) {
          OrdersReason() => 99,
          SoldOutReason() => 0,
          RunningOutReason(:final daysLeft) => daysLeft,
        },
      )
      .reduce(min);
}

/// Lo que se puede decir de un solo producto.
class _Analysis {
  _Analysis(this.candidate, List<CustomerOrder> orders, DateTime now) {
    final product = candidate.stock.product;
    final id = product.id;
    final shelfLife = max(1, product.shelfLifeDays);
    final movement = candidate.movement;

    // 1. Encargos. Solo los que, hecho hoy, todavía llegarían buenos.
    final coming = movement.unitsInProgress + candidate.plannedUnits;
    final needs = OrderNeeds.calculate(
      orders: [
        for (final order in orders)
          if (order.daysLeft(now) <= shelfLife) order,
      ],
      stockAtHome: {id: candidate.stock.availableAtHome},
      inProgress: {id: coming},
    );
    final need = needs.toBake.where((n) => n.productId == id).firstOrNull;
    if (need != null) {
      reasons.add(OrdersReason(units: need.units, dueAt: need.earliestDueAt));
    }
    final promised = needs.lines
        .where((l) => l.productId == id)
        .fold(0, (sum, l) => sum + l.needed - l.toBake);

    // 2. Lo que vende contra lo que queda.
    final start = now.subtract(BakeAdvice.salesWindow);
    final sales = movement.sales.where((s) => !s.at.isBefore(start)).toList();
    soldUnits = sales.fold(0, (sum, s) => sum + s.units);
    final salesDays = {
      for (final s in sales) (s.at.year, s.at.month, s.at.day),
    }.length;
    // Un día que se le acabó en unas horas cuenta como un día entero.
    final days = max(
      salesDays,
      _daysWithStock(movement.lots, shelfLife, start, now),
    );

    int ageOf(BakedLot lot) => max(0, now.difference(lot.madeAt).inDays);
    var fresh = 0;
    var expired = 0;
    var old = 0;
    int? oldAge;
    for (final lot in _settled(movement.lots)) {
      final age = ageOf(lot);
      if (age < shelfLife) {
        fresh += lot.units;
      } else {
        expired += lot.units;
      }
      // El mismo corte que los avisos de frescura de los lugares.
      if (age >= shelfLife - 1) {
        old += lot.units;
        oldAge = min(age, oldAge ?? age);
      }
    }

    var forSale = 0.0;
    if (old > (soldUnits / days).ceil()) {
      hold = OldStockHold(
        productId: id,
        productName: product.name,
        units: old,
        ageDays: oldAge!,
        shelfLifeDays: shelfLife,
      );
    } else if (soldUnits > 0 && _yield > 0) {
      final free = max(0, fresh + coming - promised);
      final left = min(free, max(0, fresh - promised));
      final daysLeft = free * days ~/ soldUnits;
      // Con un solo día de ventas se puede decir que se acabó, no cuándo.
      needsMoreDays = free > 0 && salesDays < 2;
      if (!needsMoreDays && daysLeft < 2) {
        final whileItLasts = soldUnits / days * min(shelfLife, _maxDaysOfSales);
        // Ni tampoco pedirle que haga más de lo que vendió ese día.
        final wanted = min(
          max(0.0, whileItLasts - free),
          salesDays < 2 ? soldUnits.toDouble() : double.infinity,
        );
        if (_halves(whileItLasts) == 0) {
          hold = SlowSalesHold(
            productId: id,
            productName: product.name,
            soldUnits: soldUnits,
            days: days,
          );
        } else if (_halves(wanted) > 0) {
          forSale = wanted;
          reasons.add(
            free == 0
                ? SoldOutReason(
                    soldUnits: soldUnits,
                    days: days,
                    expiredUnits: expired,
                    shelfLifeDays: shelfLife,
                  )
                : RunningOutReason(
                    soldUnits: soldUnits,
                    days: days,
                    unitsLeft: left,
                    unitsComing: free - left,
                    daysLeft: daysLeft,
                  ),
          );
        }
      }
    }
    // Un encargo manda: no se dice «haz» y «no hagas» de lo mismo.
    if (need != null) hold = null;

    // 3. Cuánto: los encargos completos; para vender, sin pasar de una doble.
    final orderUnits = need?.units ?? 0;
    final forOrders = BakeScale.batchesFor(
      units: orderUnits,
      baseYield: _yield,
    );
    final withSales = min(
      (BakeScale.options.last * 2).round(),
      _halves(orderUnits + forSale),
    );
    batches =
        forSale > 0 && withSales / 2 > forOrders.fold(0, (sum, b) => sum + b)
        ? [withSales / 2]
        : forOrders;
  }

  /// Aunque dure más, no se hace más de lo que vendería en una semana.
  static const int _maxDaysOfSales = 7;

  final BakeCandidate candidate;
  final List<BakeReason> reasons = [];
  late final List<double> batches;
  late final int soldUnits;
  bool needsMoreDays = false;
  BakeHold? hold;

  int get _yield => candidate.version?.expectedYield ?? 0;

  /// A la media tanda más cercana: para vender no hace falta que cubra justo.
  int _halves(double units) => _yield > 0 ? (units * 2 / _yield).round() : 0;

  /// Días en que tuvo algo que vender desde [start]. Los demás no dicen nada de
  /// cuánto se vende: contarlos haría ver lento lo que se acaba enseguida.
  static int _daysWithStock(
    List<BakedLot> lots,
    int shelfLife,
    DateTime start,
    DateTime now,
  ) {
    DateTime earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
    DateTime latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

    var total = Duration.zero;
    var counted = start;
    for (final lot in [...lots]..sort((a, b) => a.madeAt.compareTo(b.madeAt))) {
      final lastSold = lot.lastSoldAt ?? lot.madeAt;
      final end = earliest(
        now,
        lot.units > 0
            ? latest(lastSold, lot.madeAt.add(Duration(days: shelfLife)))
            : lastSold,
      );
      final from = latest(counted, lot.madeAt);
      if (!end.isAfter(from)) continue;
      total += end.difference(from);
      counted = end;
    }
    return max(1, (total.inMinutes / Duration.minutesPerDay).ceil());
  }

  /// Lo que se vendió de más en una tanda salió de las otras; se descuenta de
  /// las más viejas, que son las que se venden primero.
  static List<BakedLot> _settled(List<BakedLot> lots) {
    var oversold = lots.fold(0, (sum, l) => sum - min(0, l.units));
    final settled = <BakedLot>[];
    for (final lot in [...lots]..sort((a, b) => a.madeAt.compareTo(b.madeAt))) {
      final taken = min(oversold, max(0, lot.units));
      oversold -= taken;
      if (lot.units > taken) {
        settled.add(BakedLot(units: lot.units - taken, madeAt: lot.madeAt));
      }
    }
    return settled;
  }

  BakeAdviceItem toItem(
    List<PlannedRecipe> planned,
    BakePlanShopping Function(List<PlannedRecipe>) shop,
  ) {
    final product = candidate.stock.product;
    final version = _yield > 0 ? candidate.version : null;
    PlannedRecipe recipe(double multiplier) =>
        (multiplier: multiplier, ingredients: candidate.ingredients);

    final recipes = batches.map(recipe).toList();
    final shopping = shop(recipes);
    final used = {for (final s in shopping.supplies) s.supplyId};
    final hasPrice = product.defaultPriceCup > 0;
    // Con un precio en cero o una medida que no se sabe pasar, el costo sale mal.
    final costIsKnown =
        used.isNotEmpty &&
        shopping.toReview.isEmpty &&
        shopping.supplies.every((s) => s.unitPriceCup > 0);

    return BakeAdviceItem(
      productId: product.id,
      productName: product.name,
      reasons: reasons,
      version: version,
      batches: batches,
      shopping: shopping,
      bakeNow: BakeScale.options.reversed
          .where((m) => batches.isNotEmpty && m <= batches.first)
          .where((m) => shop([recipe(m)]).isReady)
          .firstOrNull,
      leavesPlanShort:
          planned.isNotEmpty &&
          shopping.isReady &&
          shop([
            ...planned,
            ...recipes,
          ]).toBuy.any((s) => used.contains(s.supplyId)),
      hasPrice: hasPrice,
      profitCup: version != null && hasPrice && costIsKnown
          ? product.defaultPriceCup * version.expectedYield -
                version.todayBatchCostCup
          : null,
    );
  }
}
