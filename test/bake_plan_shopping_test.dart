import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';

RecipeIngredient _ing(String supplyId, double quantity, String unit) =>
    RecipeIngredient(
      id: 'ri_$supplyId',
      supplyId: supplyId,
      supplyName: supplyId,
      buyUnit: '',
      quantity: quantity,
      unit: unit,
      lastPriceCup: 0,
    );

Supply _supply(
  String id, {
  String unit = 'lb',
  double stock = 0,
  int price = 100,
}) => Supply(
  id: id,
  name: id,
  buyUnit: unit,
  lastPriceCup: price,
  stockQuantity: stock,
);

BakePlanShopping _calc(
  List<(double, List<RecipeIngredient>)> recipes,
  List<Supply> supplies, {
  Map<String, Map<String, double>> conversions = const {},
}) => BakePlanShopping.calculate(
  recipes: [
    for (final (multiplier, ingredients) in recipes)
      (multiplier: multiplier, ingredients: ingredients),
  ],
  supplies: supplies,
  conversions: conversions,
);

void main() {
  group('BakeScale', () {
    test('las unidades son las mismas que muestra Ingredientes', () {
      expect(BakeScale.unitsFor(100, 1.5), 150);
      expect(BakeScale.unitsFor(25, 0.5), 13);
      expect(BakeScale.unitsFor(1, 0.5), 1);
    });

    test('redondea hacia arriba a medias tandas, de dos en dos', () {
      for (final (units, baseYield, expected) in [
        (80, 100, [1.0]),
        (50, 100, [0.5]),
        (51, 100, [1.0]),
        (101, 100, [1.5]),
        (200, 100, [2.0]),
        (201, 100, [2.0, 0.5]),
        (500, 100, [2.0, 2.0, 1.0]),
        (1, 12, [0.5]),
        (0, 12, <double>[]),
        (10, 0, <double>[]),
      ]) {
        final batches = BakeScale.batchesFor(
          units: units,
          baseYield: baseYield,
        );
        expect(batches, expected, reason: '$units de $baseYield');
        expect(batches.every(BakeScale.options.contains), isTrue);
      }
    });
  });

  group('BakePlanShopping', () {
    test('suma lo compartido y descuenta lo de casa una sola vez', () {
      final shopping = _calc(
        [
          (2, [_ing('harina', 2, 'lb'), _ing('huevos', 4, 'u')]),
          (1, [_ing('harina', 1.2, 'lb'), _ing('huevos', 5, 'u')]),
        ],
        [
          _supply('harina', stock: 4.5, price: 550),
          _supply('huevos', unit: 'u', stock: 12, price: 90),
        ],
      );
      final [flour, eggs] = shopping.toBuy;
      expect(flour.neededQty, 5.2);
      expect(flour.currentStock, 4.5);
      // 5,2 − 4,5 da 0,7000000000000002: no debe verse ni subir a 0,71.
      expect(flour.suggestedBuyQty, 0.7);
      expect(flour.estimatedCostCup, 385);
      expect((eggs.neededQty, eggs.suggestedBuyQty), (13, 1));
      expect(shopping.costCup, 475);
      expect(shopping.isReady, isFalse);
    });

    test('un insumo repetido en la misma receta se suma', () {
      final shopping = _calc(
        [
          (1, [_ing('azucar', 0.1, 'lb'), _ing('azucar', 0.2, 'lb')]),
        ],
        [_supply('azucar')],
      );
      expect(shopping.toBuy.single.suggestedBuyQty, 0.3);
    });

    test(
      'pasa a la unidad de compra con la tabla o la equivalencia propia',
      () {
        final shopping = _calc(
          [
            (
              1,
              [
                _ing('leche', 500, 'ml'),
                _ing('harina', 7, 'taza'),
                _ing('vainilla', 100, 'ml'),
              ],
            ),
          ],
          [
            _supply('leche', unit: 'L'),
            _supply('harina'),
            _supply('vainilla', unit: 'botella'),
          ],
          conversions: {
            'harina': {'taza': 7},
            'vainilla': {'ml': 400},
          },
        );
        expect(
          [for (final s in shopping.toBuy) (s.supplyId, s.suggestedBuyQty)],
          // Las botellas se compran enteras.
          [('leche', 0.5), ('harina', 1.0), ('vainilla', 1.0)],
        );
        expect(shopping.toBuy.last.neededQty, 0.25);
      },
    );

    test('una medida que no sabe pasar se avisa y nunca se calcula', () {
      final shopping = _calc(
        [
          (2, [_ing('aceite', 400, 'g'), _ing('aceite', 1, 'L')]),
          (1, [_ing('harina', 1, 'lb')]),
        ],
        [_supply('aceite', unit: 'L'), _supply('harina', stock: 9)],
      );
      expect(shopping.toBuy, isEmpty);
      final oil = shopping.toReview.single;
      expect(oil.recipeAmounts, {'g': 800, 'L': 2});
      expect((oil.suggestedBuyQty, oil.estimatedCostCup), (0, 0));
      expect(shopping.isReady, isFalse);
    });

    test('redondeo: ni ruido de decimales ni compras de 0,0001', () {
      double buy(double need, double stock, String unit) => _calc(
        [
          (1, [_ing('x', need, unit)]),
        ],
        [_supply('x', unit: unit, stock: stock)],
      ).supplies.single.suggestedBuyQty;
      for (final (need, stock, unit, expected) in [
        (1.0, 0.9999, 'lb', 0.0),
        (0.3, 0.1, 'kg', 0.2),
        (1.234, 0.0, 'kg', 1.24),
        // 4 g de levadura que se compra por kg es una compra de verdad.
        (0.004, 0.0, 'kg', 0.01),
        (2.5, 1.0, 'u', 2.0),
        (333.4, 0.0, 'g', 334.0),
        (250.0, 100.0, 'ml', 150.0),
        (2.0, 5.0, 'lb', 0.0),
      ]) {
        expect(
          buy(need, stock, unit),
          expected,
          reason: '$need − $stock $unit',
        );
      }
    });

    test('sin precio no inventa costo y lo cuenta aparte', () {
      final shopping = _calc(
        [
          (1, [_ing('canela', 1, 'lb'), _ing('harina', 1, 'lb')]),
        ],
        [_supply('canela', price: 0), _supply('harina', price: 550)],
      );
      expect(shopping.costCup, 550);
      expect(shopping.unpricedCount, 1);
    });

    test('tienes todo solo si hay ingredientes y nada que comprar', () {
      final ready = _calc(
        [
          (1, [_ing('harina', 2, 'lb')]),
        ],
        [_supply('harina', stock: 2)],
      );
      expect(ready.isReady, isTrue);
      expect(ready.supplies.single.neededQty, 2);
      expect(_calc([(1, [])], []).isReady, isFalse);
      expect(_calc([], []).supplies, isEmpty);
    });
  });
}
