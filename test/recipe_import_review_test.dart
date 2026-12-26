import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/catalog/models.dart';

Supply _supply(
  String name, {
  String buyUnit = 'lb',
  double stock = 0,
  int price = 100,
}) => Supply(
  id: 'id_$name',
  name: name,
  buyUnit: buyUnit,
  lastPriceCup: price,
  stockQuantity: stock,
);

ImportedIngredient _ing(
  String name, [
  double? quantity,
  String? unit,
  String? buyUnit,
  double? unitsPerBuyUnit,
]) => ImportedIngredient(
  name: name,
  quantity: quantity,
  unit: unit,
  originalText: name,
  buyUnit: buyUnit,
  unitsPerBuyUnit: unitsPerBuyUnit,
);

RecipeImportReview _review(
  List<ImportedIngredient> ingredients,
  List<Supply> supplies, [
  Map<String, Map<String, double>> conversions = const {},
]) => RecipeImportReview(
  ingredients: ingredients,
  supplies: supplies,
  conversions: conversions,
);

void main() {
  group('Unidades convertibles', () {
    test('ningún par distinto de la tabla vale 1: 1 significa desconocido', () {
      // Si esto cambia, [SupplyCostMath.isConvertible] deja de ser fiable.
      const known = {
        'lb': {'taza', 'cda', 'oz', 'g', 'kg'},
        'oz': {'lb', 'g', 'kg', 'taza', 'cda'},
        'kg': {'lb', 'oz', 'g', 'taza', 'cda'},
        'g': {'lb', 'oz', 'kg', 'taza', 'cda'},
        'L': {'taza', 'cda', 'ml'},
        'ml': {'L', 'taza', 'cda'},
        // Cada botella trae lo suyo: sin equivalencia propia no se adivina.
        'botella': <String>{},
        'u': <String>{},
        'paquete': <String>{},
      };
      for (final buy in UnitConverter.buyUnits) {
        for (final recipe in UnitConverter.recipeUnits) {
          expect(
            SupplyCostMath.isConvertible(recipeUnit: recipe, buyUnit: buy),
            recipe == buy || known[buy]!.contains(recipe),
            reason: '$recipe → $buy',
          );
        }
      }
    });

    test('una equivalencia propia vale aunque sea 1 a 1', () {
      bool convertible(Map<String, double> custom) =>
          SupplyCostMath.isConvertible(
            recipeUnit: 'kg',
            buyUnit: 'L',
            customConversions: custom,
          );
      expect(convertible({'kg': 1}), isTrue);
      expect(convertible({'kg': 0}), isFalse);
      expect(convertible({'g': 900}), isFalse);
    });

    test('una botella se pregunta, salvo que el insumo ya la tenga', () {
      final vanilla = _supply('Vainilla', buyUnit: 'botella', price: 800);
      final lines = [_ing('Vainilla', 1, 'cda')];
      final review = _review(lines, [vanilla]);
      final line = review.lines.single;
      expect(review.stateOf(line), ImportLineState.needsEquivalence);
      // 400 ml, no los 750 de la tabla: 26,67 cucharadas.
      review.setEquivalence(line.id, 400 / 15);
      expect(review.neededInBuyUnit(vanilla.id), closeTo(15 / 400, 1e-9));

      final known = _review(
        lines,
        [vanilla],
        {
          vanilla.id: {'cda': 20},
        },
      );
      expect(known.neededInBuyUnit(vanilla.id), closeTo(1 / 20, 1e-9));

      final rum = _supply('Ron', buyUnit: 'L');
      final byBottle = _review([_ing('Ron', 1, 'botella')], [rum]);
      expect(
        byBottle.stateOf(byBottle.lines.single),
        ImportLineState.needsEquivalence,
      );
    });
  });

  group('Emparejar insumos', () {
    final pantry = [
      for (final name in [
        'Harina',
        'Azúcar',
        'Huevos',
        'Manteca',
        'Vainilla',
        'Aceite',
        'Leche',
        'Limón',
        'Nuez',
        'Sal',
        'Leche en polvo',
        'Agua',
      ])
        _supply(name),
    ];

    const clear = {
      'harina': 'Harina',
      'HARINA': 'Harina',
      'Harina de trigo': 'Harina',
      'harina blanca': 'Harina',
      'azucar': 'Azúcar',
      'Azúcar blanca': 'Azúcar',
      'azúcares': 'Azúcar',
      'huevo': 'Huevos',
      'Huevos grandes': 'Huevos',
      'limones': 'Limón',
      'nueces': 'Nuez',
      'Aceite vegetal': 'Aceite',
      'aceites': 'Aceite',
      'leche': 'Leche',
      'leche entera': 'Leche',
      'Agua tibia': 'Agua',
      'Sal (al gusto)': 'Sal',
      'leche  en   polvo': 'Leche en polvo',
    };
    clear.forEach((name, expected) {
      test('«$name» es $expected', () {
        expect(SupplyMatcher.match(name, pantry).supply?.name, expected);
      });
    });

    const doubtful = {
      'Harina de maíz': 'Harina',
      'Azúcar morena': 'Azúcar',
      'Leche condensada': 'Leche',
      'Esencia de vainilla': 'Vainilla',
      'Aceite de oliva': 'Aceite',
    };
    doubtful.forEach((name, candidate) {
      test('«$name» se pregunta, no se adivina', () {
        final match = SupplyMatcher.match(name, pantry);
        expect(match.supply, isNull);
        expect(match.candidates.map((s) => s.name), contains(candidate));
      });
    });

    for (final name in [
      'Mantequilla',
      'Polvo de hornear',
      'Mantequilla sin sal',
      'Salsa de tomate',
      'Chocolate',
      '???',
    ]) {
      test('«$name» no se parece a nada', () {
        final match = SupplyMatcher.match(name, pantry);
        expect(match.supply, isNull);
        expect(match.candidates, isEmpty);
      });
    }

    test('gana el nombre completo; si empatan, pregunta', () {
      final both = [_supply('Harina'), _supply('Harina de trigo')];
      expect(
        SupplyMatcher.match('harina de trigo', both).supply?.name,
        'Harina de trigo',
      );
      final tie = [_supply('Harina de trigo'), _supply('Harina blanca')];
      final match = SupplyMatcher.match('Harina', tie);
      expect(match.supply, isNull);
      expect(match.candidates, hasLength(2));
    });

    test('«chocolate blanco» no es cualquier chocolate', () {
      expect(
        SupplyMatcher.match('Chocolate blanco', [_supply('Chocolate')]).supply,
        isNull,
      );
    });
  });

  group('Estado de cada ingrediente', () {
    test('compara con el almacén en la unidad de compra', () {
      final review = _review(
        [
          _ing('Harina', 454, 'g'),
          _ing('Azúcar', 2, 'lb'),
          _ing('Canela', 1, 'cda'),
        ],
        [_supply('Harina', stock: 1), _supply('Azúcar', stock: 0.5)],
      );
      final [flour, sugar, cinnamon] = review.lines;
      expect(review.stateOf(flour), ImportLineState.enough);
      expect(review.stateOf(sugar), ImportLineState.low);
      expect(review.shortageInLineUnit(sugar), closeTo(1.5, 1e-9));
      expect(review.stateOf(cinnamon), ImportLineState.missing);
      expect(review.enoughCount, 1);
      expect(review.pendingCount, 1);
    });

    test('usa las equivalencias del insumo y da lo que falta en la unidad de '
        'la receta', () {
      final review = _review(
        [_ing('Harina', 7, 'taza')],
        [_supply('Harina', stock: 1)],
        {
          'id_Harina': {'taza': 3.5},
        },
      );
      expect(review.stateOf(review.lines.single), ImportLineState.low);
      expect(
        review.shortageInLineUnit(review.lines.single),
        closeTo(3.5, 1e-9),
      );
    });

    test('dos ingredientes del mismo insumo se comparan sumados', () {
      final review = _review(
        [_ing('Harina', 0.6, 'lb'), _ing('Harina de trigo', 0.6, 'lb')],
        [_supply('Harina', stock: 1)],
      );
      for (final line in review.lines) {
        expect(review.stateOf(line), ImportLineState.low);
        expect(review.isShared(line), isTrue);
      }
      expect(review.shortageInLineUnit(review.lines.first), closeTo(0.2, 1e-9));
    });

    test('pide la cantidad o la unidad que no vino', () {
      final review = _review(
        [_ing('Sal'), _ing('Harina', 2)],
        [_supply('Sal'), _supply('Harina', stock: 9)],
      );
      expect(review.stateOf(review.lines[0]), ImportLineState.needsQuantity);
      expect(review.stateOf(review.lines[1]), ImportLineState.needsUnit);
      expect(review.pendingCount, 2);

      review
        ..setQuantity(review.lines[0].id, 1)
        ..setUnit(review.lines[0].id, 'cda')
        ..setUnit(review.lines[1].id, 'lb');
      expect(review.stateOf(review.lines[0]), ImportLineState.low);
      expect(review.stateOf(review.lines[1]), ImportLineState.enough);
      expect(review.pendingCount, 0);
    });

    test('un parecido dudoso se confirma o se descarta', () {
      final review = _review(
        [_ing('Harina de maíz', 1, 'lb')],
        [_supply('Harina', stock: 9)],
      );
      final line = review.lines.single;
      expect(review.stateOf(line), ImportLineState.needsMatch);

      review.rejectCandidates(line.id);
      expect(review.stateOf(review.lines.single), ImportLineState.missing);
      review.assign(line.id, 'id_Harina');
      expect(review.stateOf(review.lines.single), ImportLineState.enough);
    });
  });

  group('Unidades que no se pueden pasar', () {
    test('400 g de algo que se compra por L nunca cuentan como 400 L', () {
      final review = _review(
        [_ing('Aceite', 400, 'g')],
        [_supply('Aceite', buyUnit: 'L', stock: 1)],
      );
      final id = review.lines.single.id;
      expect(
        review.stateOf(review.lines.single),
        ImportLineState.needsEquivalence,
      );
      expect(review.pendingCount, 1);
      expect(review.neededInBuyUnit('id_Aceite'), 0);

      review.setEquivalence(id, 800);
      expect(review.stateOf(review.lines.single), ImportLineState.enough);
      expect(review.neededInBuyUnit('id_Aceite'), closeTo(0.5, 1e-9));
      final draft = _draft(review);
      expect(draft.newConversions.keys, ['id_Aceite']);
      final conversion = draft.newConversions['id_Aceite']!.single;
      expect(conversion.recipeUnit, 'g');
      expect(conversion.unitsPerBuyUnit, 800);
    });

    test('también se resuelve cambiando la unidad, sin guardar nada extra', () {
      final review = _review(
        [_ing('Aceite', 400, 'g')],
        [_supply('Aceite', buyUnit: 'L', stock: 1)],
      );
      final id = review.lines.single.id;
      review
        ..setEquivalence(id, 800)
        ..setUnit(id, 'ml');
      expect(review.stateOf(review.lines.single), ImportLineState.enough);
      expect(_draft(review).newConversions, isEmpty);
    });

    test('no toca la medida de un insumo que ya se puede pasar', () {
      final review = _review(
        [_ing('Harina', 7, 'taza', 'lb', 5)],
        [_supply('Harina', stock: 9)],
        {
          'id_Harina': {'taza': 3.5},
        },
      );
      final line = review.lines.single;
      expect(review.stateOf(line), ImportLineState.enough);
      review.setEquivalence(line.id, 99);
      expect(review.neededInBuyUnit('id_Harina'), closeTo(2, 1e-9));
      expect(_draft(review).newConversions, isEmpty);
      // Se avisa que quien la mandó mide distinto.
      final note = review.measureDifference(line)!;
      expect(note.mine, closeTo(3.5, 1e-9));
      expect(note.theirs, closeTo(5, 1e-9));
    });

    test('propone la equivalencia que se puede deducir', () {
      final fromFile = _review(
        [_ing('Miel', 2, 'taza', 'kg', 3)],
        [_supply('Miel', buyUnit: 'u')],
      );
      expect(fromFile.suggestedEquivalence(fromFile.lines.single), isNull);

      final sameMeasure = _review(
        [_ing('Aceite', 400, 'g', 'ml', 0.9)],
        [_supply('Aceite', buyUnit: 'L')],
      );
      expect(
        sameMeasure.suggestedEquivalence(sameMeasure.lines.single),
        closeTo(900, 1e-6),
      );

      final own = _review(
        [_ing('Aceite', 1, 'kg')],
        [_supply('Aceite', buyUnit: 'L')],
        {
          'id_Aceite': {'g': 900},
        },
      );
      expect(own.suggestedEquivalence(own.lines.single), closeTo(0.9, 1e-9));
    });
  });

  group('Insumos nuevos', () {
    test('por comprar: stock 0 y mínimo igual a lo que pide la receta', () {
      final review = _review([_ing('Canela', 100, 'g')], const []);
      final id = review.lines.single.id;
      review.addNew(
        id,
        name: 'Canela',
        buyUnit: review.defaultBuyUnit(review.lines.single),
        toBuy: true,
      );
      expect(review.stateOf(review.lines.single), ImportLineState.toBuy);
      final supply = _draft(review).newSupplies.values.single;
      expect(supply.buyUnit, 'kg');
      expect(supply.priceCup, 0);
      expect(supply.minStock, closeTo(0.1, 1e-9));
      expect(review.unpricedNames, ['Canela']);
    });

    test('lo que ya tiene en casa se crea sin mínimo', () {
      final review = _review([_ing('Canela', 1, 'cda')], const []);
      review.addNew(
        review.lines.single.id,
        name: 'Canela',
        buyUnit: 'lb',
        priceCup: 300,
        toBuy: false,
      );
      expect(review.stateOf(review.lines.single), ImportLineState.added);
      expect(_draft(review).newSupplies.values.single.minStock, 0);
      expect(review.unpricedNames, isEmpty);
    });

    test('el mismo nombre dos veces crea un solo insumo con la suma', () {
      final review = _review([
        _ing('Azúcar', 200, 'g'),
        _ing('Canela', 1, 'cda'),
        _ing('azucar', 100, 'g'),
      ], const [])..addAllMissing();
      final draft = _draft(review);
      expect(draft.newSupplies, hasLength(2));
      final sugar = draft.newSupplies.values.first;
      expect(sugar.name, 'Azúcar');
      expect(sugar.minStock, closeTo(0.3, 1e-9));
      expect(draft.version.ingredients, hasLength(2));
      expect(draft.version.ingredients.first.quantity, closeTo(300, 1e-9));
    });

    test('hereda la medida de quien la mandó, pasada a su unidad', () {
      final review = _review([_ing('Miel', 2, 'taza', 'g', 0.004)], const []);
      final line = review.lines.single;
      expect(review.defaultBuyUnit(line), 'kg');
      review.addNew(line.id, name: 'Miel', buyUnit: 'kg', toBuy: true);
      final supply = _draft(review).newSupplies.values.single;
      expect(supply.conversions.single.recipeUnit, 'taza');
      expect(supply.conversions.single.unitsPerBuyUnit, closeTo(4, 1e-9));
      expect(supply.minStock, closeTo(0.5, 1e-9));
    });

    test('con una unidad que no se puede pasar también pregunta', () {
      final review = _review([_ing('Miel', 2, 'taza')], const []);
      final id = review.lines.single.id;
      review.addNew(id, name: 'Miel', buyUnit: 'u', toBuy: true);
      expect(
        review.stateOf(review.lines.single),
        ImportLineState.needsEquivalence,
      );
      review.setEquivalence(id, 4);
      final supply = _draft(review).newSupplies.values.single;
      expect(supply.conversions.single.unitsPerBuyUnit, 4);
      expect(supply.minStock, closeTo(0.5, 1e-9));
    });

    test('anotado antes de saber cuánto lleva: el mínimo es el final', () {
      final review = _review([
        _ing('Huevos'),
        _ing('Canela', 100, 'g'),
      ], const [])..addAllMissing();
      final [eggs, cinnamon] = [for (final l in review.lines) l.id];
      review
        ..setQuantity(eggs, 6)
        ..setUnit(eggs, 'u')
        ..setQuantity(cinnamon, 300);
      // Los huevos se compran por unidad, no por la libra supuesta al inicio.
      expect(review.stateOf(review.lines.first), ImportLineState.toBuy);
      final supplies = _draft(review).newSupplies.values.toList();
      expect(supplies.first.buyUnit, 'u');
      expect(supplies.first.minStock, 6);
      expect(supplies.last.minStock, closeTo(0.3, 1e-9));
    });

    test('la unidad de compra que eligió el usuario no cambia sola', () {
      final review = _review([_ing('Huevos')], const []);
      final id = review.lines.single.id;
      review
        ..addNew(id, name: 'Huevos', buyUnit: 'paquete', toBuy: true)
        ..setQuantity(id, 6)
        ..setUnit(id, 'u');
      expect(
        review.stateOf(review.lines.single),
        ImportLineState.needsEquivalence,
      );
      // Se puede corregir agregándolo otra vez.
      review.addNew(id, name: 'Huevos', buyUnit: 'u', toBuy: true);
      expect(_draft(review).newSupplies.values.single.buyUnit, 'u');
    });

    test('no duplica un insumo que ya existe con ese nombre', () {
      final review = _review(
        [_ing('Margarina', 1, 'lb')],
        [_supply('Manteca', stock: 9)],
      );
      review.addNew(
        review.lines.single.id,
        name: ' manteca ',
        buyUnit: 'lb',
        toBuy: true,
      );
      expect(review.stateOf(review.lines.single), ImportLineState.enough);
      expect(_draft(review).newSupplies, isEmpty);
    });

    test('quitar el ingrediente no deja insumos sueltos', () {
      final review = _review([
        _ing('Canela', 1, 'cda'),
        _ing('Miel', 1, 'cda'),
      ], const [])..addAllMissing();
      final removed = review.remove(review.lines.first.id)!;
      expect(_draft(review).newSupplies.values.single.name, 'Miel');
      review.restore(removed.$1, removed.$2);
      expect(review.lines.first.source.name, 'Canela');
      expect(_draft(review).newSupplies, hasLength(2));
    });
  });

  test('al guardar suma las líneas del mismo insumo en una sola', () {
    final review = _review(
      [
        _ing('Harina', 454, 'g'),
        _ing('Sal', 1, 'cda'),
        _ing('Harina de trigo', 1, 'lb'),
      ],
      [_supply('Harina', stock: 9), _supply('Sal', stock: 9)],
    );
    final ingredients = _draft(review).version.ingredients;
    expect(ingredients.map((i) => i.supplyId), ['id_Harina', 'id_Sal']);
    expect(ingredients.first.unit, 'g');
    expect(ingredients.first.quantity, closeTo(908, 1e-6));
  });

  test('sin ingredientes no hay receta', () {
    final review = _review([_ing('Sal', 1, 'cda')], [_supply('Sal')]);
    expect(review.isReady, isTrue);
    review.remove(review.lines.single.id);
    expect(review.isReady, isFalse);
  });
}

RecipeImportDraft _draft(RecipeImportReview review) => review.buildDraft(
  productId: 'p1',
  title: 'Prueba',
  expectedYield: 10,
  stages: const [],
);
