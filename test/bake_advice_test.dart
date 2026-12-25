import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/commerce/models.dart';

final DateTime _now = DateTime(2026, 12, 28, 8);
DateTime _ago(int days, [int hours = 0]) =>
    _now.subtract(Duration(days: days, hours: hours));

/// Un producto que rinde 20 por tanda, dura 4 días y cuesta 30 cada uno.
BakeCandidate _product(
  String id, {
  int home = 0,
  int? inPlaces,
  int madeDaysAgo = 1,
  List<BakedLot>? lots,
  List<ProductSale> sales = const [],
  int inProgress = 0,
  int planned = 0,
  int shelf = 4,
  int price = 50,
  int batchCost = 600,
  int yieldUnits = 20,
  bool hasRecipe = true,
  double flour = 1,
  String supplyId = 'harina',
  String unit = 'lb',
}) => BakeCandidate(
  stock: ProductWithStock(
    product: Product(
      id: id,
      name: id,
      unitName: 'u',
      shelfLifeDays: shelf,
      defaultPriceCup: price,
    ),
    availableAtHome: home,
  ),
  version: hasRecipe
      ? VersionPricingOption(
          versionId: 'v_$id',
          productId: id,
          productName: id,
          versionCode: 'v1',
          versionTitle: '',
          expectedYield: yieldUnits,
          currentPriceCup: price,
          todayUnitCostCup: batchCost ~/ yieldUnits,
          todayBatchCostCup: batchCost,
        )
      : null,
  ingredients: [
    if (hasRecipe)
      RecipeIngredient(
        id: 'i_$id',
        supplyId: supplyId,
        supplyName: supplyId,
        buyUnit: 'lb',
        quantity: flour,
        unit: unit,
        lastPriceCup: 1,
      ),
  ],
  movement: ProductMovement(
    lots:
        lots ??
        [
          // Lo ya vendido de una tanda vieja: solo dice desde cuándo la hace.
          BakedLot(units: 0, madeAt: _ago(10), lastSoldAt: _now),
          BakedLot(units: home + (inPlaces ?? 0), madeAt: _ago(madeDaysAgo)),
        ],
    sales: sales,
    unitsInProgress: inProgress,
  ),
  plannedUnits: planned,
);

/// [perDay] al día durante los últimos 10 días.
List<ProductSale> _steady(int perDay) => [
  for (var day = 0; day < 10; day++) (units: perDay, at: _ago(day, 1)),
];

CustomerOrder _order(String productId, int units, {int dueIn = 1}) =>
    CustomerOrder(
      id: 'o_${productId}_$dueIn',
      customerName: 'Ana',
      dueDay: DateTime.utc(2026, 12, 28 + dueIn),
      status: OrderStatus.pending,
      lines: [
        OrderLine(
          productId: productId,
          productName: productId,
          units: units,
          unitPriceCup: 50,
        ),
      ],
      createdAt: _ago(1),
      updatedAt: _ago(1),
    );

Supply _supply(String id, {double stock = 100, int price = 100}) => Supply(
  id: id,
  name: id,
  buyUnit: 'lb',
  lastPriceCup: price,
  stockQuantity: stock,
);

BakeAdvice _advise(
  List<BakeCandidate> candidates, {
  List<CustomerOrder> orders = const [],
  List<PlannedRecipe> planned = const [],
  double flour = 100,
  int flourPrice = 100,
}) => BakeAdvice.calculate(
  now: _now,
  candidates: candidates,
  orders: orders,
  planned: planned,
  supplies: [
    _supply('harina', stock: flour, price: flourPrice),
    _supply('azúcar'),
  ],
);

/// Razón en una línea para comparar de un vistazo.
String _reason(BakeReason reason) => switch (reason) {
  OrdersReason(:final units, :final dueAt) =>
    'encargos $units para el ${dueAt.day}',
  SoldOutReason(:final soldUnits, :final days, :final expiredUnits) =>
    'agotado: $soldUnits en $days, viejos $expiredUnits',
  RunningOutReason(
    :final soldUnits,
    :final days,
    :final unitsLeft,
    :final unitsComing,
    :final daysLeft,
  ) =>
    'en $daysLeft: $soldUnits en $days, quedan $unitsLeft, vienen $unitsComing',
};

String _hold(BakeHold hold) => switch (hold) {
  OldStockHold(:final units, :final ageDays, :final shelfLifeDays) =>
    '${hold.productName}: $units de $ageDays, dura $shelfLifeDays',
  SlowSalesHold(:final soldUnits, :final days) =>
    '${hold.productName}: lento, $soldUnits en $days',
};

void main() {
  group('qué y cuánto', () {
    final cases =
        <
          String,
          ({
            BakeCandidate product,
            List<CustomerOrder> orders,
            List<double> batches,
            List<String> reasons,
          })
        >{
          'encargo: sube a la media tanda que lo cubre': (
            product: _product('pan'),
            orders: [_order('pan', 21)],
            batches: [1.5],
            reasons: ['encargos 21 para el 29'],
          ),
          'encargo grande: varias horneadas': (
            product: _product('pan'),
            orders: [_order('pan', 45)],
            batches: [2, 0.5],
            reasons: ['encargos 45 para el 29'],
          ),
          'encargo cubierto por lo de casa, el horno y el plan': (
            product: _product('pan', home: 10, inProgress: 20, planned: 20),
            orders: [_order('pan', 50)],
            batches: [],
            reasons: [],
          ),
          'encargo cubierto a medias': (
            product: _product('pan', home: 10, planned: 20),
            orders: [_order('pan', 45)],
            batches: [1],
            reasons: ['encargos 15 para el 29'],
          ),
          'encargo tan lejos que hecho hoy no llegaría fresco': (
            product: _product('pan'),
            orders: [_order('pan', 20, dueIn: 5)],
            batches: [],
            reasons: [],
          ),
          'se acaba mañana': (
            product: _product('pan', home: 9, sales: _steady(5)),
            orders: [],
            // 5 al día por 4 días son 20, menos 9.
            batches: [0.5],
            reasons: ['en 1: 50 en 10, quedan 9, vienen 0'],
          ),
          'lo que está en los lugares también cuenta': (
            product: _product('pan', home: 2, inPlaces: 10, sales: _steady(5)),
            orders: [],
            batches: [],
            reasons: [],
          ),
          'le queda para dos días más': (
            product: _product('pan', home: 10, sales: _steady(5)),
            orders: [],
            batches: [],
            reasons: [],
          ),
          'agotado': (
            product: _product('pan', sales: _steady(5)),
            orders: [],
            batches: [1],
            reasons: ['agotado: 50 en 10, viejos 0'],
          ),
          'el plan ya lo cubre': (
            product: _product('pan', sales: _steady(5), planned: 20),
            orders: [],
            batches: [],
            reasons: [],
          ),
          'el horno lo cubre a medias': (
            product: _product('pan', home: 3, sales: _steady(5), inProgress: 5),
            orders: [],
            batches: [0.5],
            reasons: ['en 1: 50 en 10, quedan 3, vienen 5'],
          ),
          'lo de casa es de un encargo: no queda para vender': (
            product: _product('pan', home: 9, sales: _steady(5)),
            orders: [_order('pan', 9)],
            batches: [1],
            reasons: ['agotado: 50 en 10, viejos 0'],
          ),
          'encargo y venta juntos': (
            product: _product('pan', sales: _steady(5)),
            orders: [_order('pan', 20)],
            batches: [2],
            reasons: ['encargos 20 para el 29', 'agotado: 50 en 10, viejos 0'],
          ),
          'lo que se vende mucho no pasa de una doble': (
            product: _product('pan', sales: _steady(50)),
            orders: [],
            batches: [2],
            reasons: ['agotado: 500 en 10, viejos 0'],
          ),
          'dura un mes: para una semana como mucho': (
            product: _product('pan', sales: _steady(4), shelf: 30),
            orders: [],
            batches: [1.5],
            reasons: ['agotado: 40 en 10, viejos 0'],
          ),
          'lo que se vendió hace más de dos semanas no cuenta': (
            product: _product(
              'pan',
              lots: [BakedLot(units: 0, madeAt: _ago(40), lastSoldAt: _now)],
              sales: [
                (units: 900, at: _ago(15)),
                (units: 28, at: _ago(3)),
                (units: 28, at: _ago(5)),
              ],
            ),
            orders: [],
            batches: [1],
            reasons: ['agotado: 56 en 14, viejos 0'],
          ),
          'vendido de más en una tanda sale de las otras': (
            product: _product(
              'pan',
              lots: [
                BakedLot(units: 6, madeAt: _ago(9)),
                BakedLot(units: -8, madeAt: _ago(2), lastSoldAt: _now),
                BakedLot(units: 11, madeAt: _ago(1)),
              ],
              sales: _steady(5),
            ),
            orders: [],
            batches: [0.5],
            reasons: ['en 1: 50 en 10, quedan 9, vienen 0'],
          ),
          'se le acaba el mismo día: cada día cuenta entero': (
            product: _product(
              'pan',
              lots: [
                for (var d = 1; d <= 5; d++)
                  BakedLot(units: 0, madeAt: _ago(d, 4), lastSoldAt: _ago(d)),
              ],
              sales: [for (var d = 1; d <= 5; d++) (units: 20, at: _ago(d))],
            ),
            orders: [],
            batches: [2],
            reasons: ['agotado: 100 en 5, viejos 0'],
          ),
          'se le acaba el mismo día, pero hoy tiene para dos': (
            product: _product(
              'pan',
              lots: [
                for (var d = 1; d <= 5; d++)
                  BakedLot(units: 0, madeAt: _ago(d, 4), lastSoldAt: _ago(d)),
                BakedLot(units: 40, madeAt: _ago(0, 1)),
              ],
              sales: [for (var d = 1; d <= 5; d++) (units: 20, at: _ago(d))],
            ),
            orders: [],
            batches: [],
            reasons: [],
          ),
          'los días sin nada que vender no cuentan': (
            product: _product(
              'pan',
              lots: [
                BakedLot(units: 0, madeAt: _ago(9), lastSoldAt: _ago(8)),
                BakedLot(units: 0, madeAt: _ago(5), lastSoldAt: _ago(4, 12)),
              ],
              sales: [(units: 5, at: _ago(8)), (units: 5, at: _ago(4, 12))],
            ),
            orders: [],
            batches: [1],
            reasons: ['agotado: 10 en 2, viejos 0'],
          ),
        };
    for (final MapEntry(key: name, value: c) in cases.entries) {
      test(name, () {
        final suggestion = _advise([
          c.product,
        ], orders: c.orders).suggestions.firstOrNull;
        expect(suggestion?.batches ?? const <double>[], c.batches);
        expect(suggestion?.reasons.map(_reason) ?? const <String>[], c.reasons);
      });
    }
  });

  group('lo que sigue sin vender', () {
    test('viejo y más de lo que vende en un día: lo dice y no sugiere más', () {
      final advice = _advise([
        _product('panqué', home: 12, madeDaysAgo: 3),
        // Pasados sus días y todavía ahí: hizo de más.
        _product('pan', home: 6, madeDaysAgo: 6, sales: _steady(5)),
      ]);
      expect(advice.suggestions, isEmpty);
      expect(advice.holds.map(_hold), [
        'panqué: 12 de 3, dura 4',
        'pan: 6 de 6, dura 4',
      ]);
    });

    test('unas pocas viejas no frenan, y las pasadas no cuentan', () {
      final advice = _advise([
        _product('pan', home: 4, madeDaysAgo: 4, sales: _steady(5)),
      ]);
      expect(advice.holds, isEmpty);
      expect(advice.suggestions.single.reasons.map(_reason), [
        'agotado: 50 en 10, viejos 4',
      ]);
    });

    test('un encargo manda sobre lo viejo', () {
      final advice = _advise(
        [_product('pan', home: 6, madeDaysAgo: 3)],
        orders: [_order('pan', 16)],
      );
      expect(advice.suggestions.single.batches, [0.5]);
      expect(advice.holds, isEmpty);
    });

    test('se vende tan poco que se echaría a perder', () {
      final advice = _advise([
        _product(
          'flan',
          sales: [(units: 1, at: _ago(2)), (units: 1, at: _ago(6))],
        ),
      ]);
      expect(advice.suggestions, isEmpty);
      expect(advice.holds.map(_hold), ['flan: lento, 2 en 10']);
    });
  });

  test('primero encargos, luego lo que se acaba antes; tres como mucho', () {
    final advice = _advise(
      [
        _product('mañana', home: 9, sales: _steady(5)),
        _product('ya', sales: _steady(5)),
        _product('jueves'),
        _product('martes'),
      ],
      orders: [_order('jueves', 5, dueIn: 3), _order('martes', 5)],
    );
    expect(
      [for (final s in advice.suggestions) s.productName],
      ['martes', 'jueves', 'ya'],
    );
  });

  test('entre iguales: lo que puede hacer hoy y después lo que más deja', () {
    final advice = _advise([
      _product('sin azúcar', sales: _steady(5), flour: 500, price: 900),
      _product('pierde', sales: _steady(5), price: 20),
      _product('sin precio', sales: _steady(5), price: 0),
      _product('deja más', sales: _steady(5), price: 90),
      _product('deja menos', sales: _steady(5)),
    ]);
    expect(
      [for (final s in advice.suggestions) s.productName],
      ['deja más', 'deja menos', 'sin precio'],
    );
  });

  group('ganancia', () {
    BakeAdviceItem only(BakeCandidate product, {int flourPrice = 100}) =>
        _advise([product], flourPrice: flourPrice).suggestions.single;

    test('por tanda, al precio y al costo de hoy', () {
      final item = only(_product('pan', sales: _steady(5)));
      expect((item.profitCup, item.losesMoney), (400, false));
    });

    test('si pierde, lo dice', () {
      final item = only(_product('pan', sales: _steady(5), price: 20));
      expect((item.profitCup, item.losesMoney), (-200, true));
    });

    test('sin precio no hay cuenta', () {
      final item = only(_product('pan', sales: _steady(5), price: 0));
      expect((item.profitCup, item.losesMoney), (null, false));
      expect(item.hasPrice, isFalse);
    });

    test('con un insumo sin precio o sin equivalencia tampoco', () {
      final unpriced = only(_product('pan', sales: _steady(5)), flourPrice: 0);
      expect(unpriced.profitCup, isNull);
      expect(unpriced.unpricedSupplies, ['harina']);

      final unknown = only(_product('pan', sales: _steady(5), unit: 'paquete'));
      expect(unknown.profitCup, isNull);
      expect(unknown.shopping.toReview, hasLength(1));
      expect(unknown.bakeNow, isNull);
    });
  });

  group('insumos', () {
    // Pide 1 tanda de 2 lb.
    BakeAdviceItem withFlour(
      double flour, {
      List<PlannedRecipe> planned = const [],
    }) => _advise(
      [_product('pan', sales: _steady(5), flour: 2)],
      flour: flour,
      planned: planned,
    ).suggestions.single;

    for (final (flour, ready, bakeNow, missing) in [
      (2.0, true, 1.0, <double>[]),
      (1.2, false, 0.5, [0.8]),
      (0.9, false, null, [1.1]),
    ]) {
      test('con $flour lb', () {
        final item = withFlour(flour);
        expect(item.batches, [1]);
        expect((item.isReady, item.bakeNow), (ready, bakeNow));
        expect(item.shopping.toBuy.map((s) => s.suggestedBuyQty), missing);
      });
    }

    test('avisa si deja corto el plan, sin contarle lo que no usa', () {
      PlannedRecipe recipe(String supply, double quantity) => (
        multiplier: 1,
        ingredients: _product(
          'x',
          supplyId: supply,
          flour: quantity,
        ).ingredients,
      );
      expect(withFlour(5).leavesPlanShort, isFalse);
      expect(
        withFlour(5, planned: [recipe('harina', 3)]).leavesPlanShort,
        isFalse,
      );
      expect(
        withFlour(5, planned: [recipe('azúcar', 500)]).leavesPlanShort,
        isFalse,
      );
      final short = withFlour(5, planned: [recipe('harina', 4)]);
      expect((short.isReady, short.leavesPlanShort), (true, true));
    });
  });

  test('un encargo de algo sin receta se avisa sin inventar tandas', () {
    final item = _advise(
      [_product('pan', hasRecipe: false)],
      orders: [_order('pan', 5)],
    ).suggestions.single;
    expect(item.version, isNull);
    expect(item.batches, isEmpty);
    expect(item.toDrafts(), isEmpty);
    expect(item.profitCup, isNull);
  });

  group('qué falta para aconsejar', () {
    final oneDay = <ProductSale>[
      (units: 5, at: _ago(0, 1)),
      (units: 5, at: _ago(0, 2)),
    ];
    final cases = <String, (List<BakeCandidate>, BakeAdviceGap?)>{
      'nada anotado': ([], BakeAdviceGap.recipes),
      'productos sin receta': (
        [_product('pan', hasRecipe: false)],
        BakeAdviceGap.recipes,
      ),
      'ninguna venta': ([_product('pan', home: 9)], BakeAdviceGap.sales),
      'ventas de hace un mes': (
        [
          _product('pan', sales: [(units: 50, at: _ago(30))]),
        ],
        BakeAdviceGap.sales,
      ),
      'un solo día de ventas y todavía queda': (
        [_product('pan', home: 9, sales: oneDay)],
        BakeAdviceGap.days,
      ),
      'uno se sabe y otro no': (
        [
          _product('pan', home: 9, sales: oneDay),
          _product('flan', home: 50, sales: _steady(5)),
        ],
        null,
      ),
    };
    for (final MapEntry(key: name, value: (products, gap)) in cases.entries) {
      test(name, () {
        final advice = _advise(products);
        expect(advice.suggestions, isEmpty);
        expect(advice.gap, gap);
      });
    }

    test('con un solo día y nada en casa, solo dice lo que pasó', () {
      final item = _advise([
        _product(
          'pan',
          lots: [BakedLot(units: 0, madeAt: _ago(1), lastSoldAt: _ago(0, 1))],
          sales: oneDay,
        ),
      ]).suggestions.single;
      expect(item.reasons.map(_reason), ['agotado: 10 en 1, viejos 0']);
      expect(item.units, 10, reason: 'no más de lo que ya vendió');
    });
  });
}
