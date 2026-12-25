import 'package:recetas/domain/model/catalog/cost_calculator.dart';
import 'package:recetas/domain/model/catalog/imported_recipe.dart';
import 'package:recetas/domain/model/catalog/package_offer.dart';
import 'package:recetas/domain/model/catalog/recipe_book_models.dart';
import 'package:recetas/domain/model/catalog/recipe_version.dart';
import 'package:recetas/domain/model/catalog/supply.dart';
import 'package:recetas/domain/model/catalog/supply_matcher.dart';
import 'package:recetas/domain/model/catalog/unit_converter.dart';

/// Situación de un ingrediente frente a los insumos propios.
enum ImportLineState {
  /// Hay insumos parecidos, pero no está claro cuál es.
  needsMatch,

  /// No hay ningún insumo así.
  missing,
  needsQuantity,
  needsUnit,

  /// La unidad de la receta no se puede pasar a la de compra.
  needsEquivalence,

  /// Se creará y saldrá en la lista de compras.
  toBuy,

  /// Se creará sin pedir comprarlo.
  added,

  /// Hay, pero no alcanza para una tanda.
  low,
  enough;

  /// Falta una respuesta del usuario para poder guardar.
  bool get isPending => index <= needsEquivalence.index;
}

/// Insumo que se puede usar en la receta: propio o por crear al guardar.
class ReviewSupply {
  const ReviewSupply({
    required this.key,
    required this.name,
    required this.buyUnit,
    required this.priceCup,
    this.stock = 0,
    this.isNew = false,
    this.toBuy = false,
    this.buyUnitIsGuess = false,
  });

  /// Id del insumo existente o clave provisional del nuevo.
  final String key;
  final String name;
  final String buyUnit;
  final int priceCup;
  final double stock;
  final bool isNew;
  final bool toBuy;

  /// Se creó sin saber en qué unidad lo pide la receta.
  final bool buyUnitIsGuess;
}

class ReviewLine {
  const ReviewLine._({
    required this.id,
    required this.source,
    this.quantity,
    this.unit,
    this.supplyKey,
    this.candidateKeys = const [],
  });

  final int id;
  final ImportedIngredient source;
  final double? quantity;
  final String? unit;
  final String? supplyKey;
  final List<String> candidateKeys;

  ReviewLine _with({
    double? quantity,
    String? unit,
    String? supplyKey,
    List<String>? candidateKeys,
  }) => ReviewLine._(
    id: id,
    source: source,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    supplyKey: supplyKey ?? this.supplyKey,
    candidateKeys: candidateKeys ?? this.candidateKeys,
  );
}

/// Revisión de los ingredientes de una receta que llega de fuera. Solo guarda
/// decisiones en memoria: nada se escribe hasta usar [buildDraft].
class RecipeImportReview {
  RecipeImportReview({
    required List<ImportedIngredient> ingredients,
    required List<Supply> supplies,
    required Map<String, Map<String, double>> conversions,
  }) : _ownConversions = conversions,
       _supplies = {
         for (final s in supplies)
           s.id: ReviewSupply(
             key: s.id,
             name: s.name,
             buyUnit: s.buyUnit,
             priceCup: s.lastPriceCup,
             stock: s.stockQuantity,
           ),
       } {
    for (final (index, ingredient) in ingredients.indexed) {
      final match = SupplyMatcher.match(ingredient.name, supplies);
      _lines.add(
        ReviewLine._(
          id: index,
          source: ingredient,
          quantity: ingredient.quantity,
          unit: ingredient.unit,
          supplyKey: match.supply?.id,
          candidateKeys: [for (final s in match.candidates) s.id],
        ),
      );
    }
  }

  /// Margen para que un redondeo binario no diga que falta algo.
  static const double _epsilon = 1e-6;

  final Map<String, ReviewSupply> _supplies;
  final Map<String, Map<String, double>> _ownConversions;

  /// Equivalencias respondidas aquí o heredadas de quien mandó la receta.
  final Map<String, Map<String, double>> _addedConversions = {};
  final List<ReviewLine> _lines = [];
  int _newCount = 0;

  List<ReviewLine> get lines => List.unmodifiable(_lines);

  /// Insumos propios y los nuevos que ya usa algún ingrediente.
  List<ReviewSupply> get supplies => [
    for (final s in _supplies.values)
      if (!s.isNew || _isUsed(s.key)) s,
  ];

  bool _isUsed(String key) => _lines.any((l) => l.supplyKey == key);

  ReviewSupply? supplyOf(ReviewLine line) => _supplies[line.supplyKey];

  List<ReviewSupply> candidatesOf(ReviewLine line) => [
    for (final key in line.candidateKeys) _supplies[key]!,
  ];

  int get enoughCount =>
      _lines.where((l) => stateOf(l) == ImportLineState.enough).length;

  int get missingCount =>
      _lines.where((l) => stateOf(l) == ImportLineState.missing).length;

  int get pendingCount => _lines.where((l) => stateOf(l).isPending).length;

  bool get isReady => _lines.isNotEmpty && pendingCount == 0;

  /// Insumos de la receta sin precio: el costo saldría más bajo que el real.
  List<String> get unpricedNames => [
    for (final s in supplies)
      if (s.priceCup <= 0 && _isUsed(s.key)) s.name,
  ];

  ImportLineState stateOf(ReviewLine line) {
    final supply = supplyOf(line);
    if (supply == null) {
      return line.candidateKeys.isEmpty
          ? ImportLineState.missing
          : ImportLineState.needsMatch;
    }
    if (line.quantity == null) return ImportLineState.needsQuantity;
    if (line.unit == null) return ImportLineState.needsUnit;
    if (_factorOf(line) == null) return ImportLineState.needsEquivalence;
    if (supply.isNew) {
      return supply.toBuy ? ImportLineState.toBuy : ImportLineState.added;
    }
    return neededInBuyUnit(supply.key) - supply.stock > _epsilon
        ? ImportLineState.low
        : ImportLineState.enough;
  }

  Map<String, double> _conversionsOf(String key) => {
    ...?_ownConversions[key],
    ...?_addedConversions[key],
  };

  /// Factor de la unidad de la receta a la de compra, o `null` si no se puede.
  double? _factorOf(ReviewLine line) {
    final supply = supplyOf(line);
    final unit = line.unit;
    if (supply == null || unit == null) return null;
    final conversions = _conversionsOf(supply.key);
    final convertible = SupplyCostMath.isConvertible(
      recipeUnit: unit,
      buyUnit: supply.buyUnit,
      customConversions: conversions,
    );
    if (!convertible) return null;
    return SupplyCostMath.toBuyUnitFactor(
      recipeUnit: unit,
      buyUnit: supply.buyUnit,
      customConversions: conversions,
    );
  }

  /// Lo que pide una tanda de ese insumo, sumando todas las líneas que lo usan.
  double neededInBuyUnit(String supplyKey) {
    var total = 0.0;
    for (final line in _lines) {
      if (line.supplyKey != supplyKey) continue;
      total += (line.quantity ?? 0) * (_factorOf(line) ?? 0);
    }
    return total;
  }

  /// Lo que falta del insumo de [line], en la unidad de la receta.
  double shortageInLineUnit(ReviewLine line) {
    final supply = supplyOf(line);
    final factor = _factorOf(line);
    if (supply == null || factor == null) return 0;
    final shortage = neededInBuyUnit(supply.key) - supply.stock;
    return shortage > _epsilon ? shortage / factor : 0;
  }

  /// Otra línea usa el mismo insumo: al guardar se suman en una sola.
  bool isShared(ReviewLine line) =>
      line.supplyKey != null &&
      _lines.where((l) => l.supplyKey == line.supplyKey).length > 1;

  /// Medida de quien mandó la receta expresada por unidad de compra de [supply].
  double? _inheritedEquivalence(ReviewLine line, ReviewSupply supply) {
    final amount = line.source.unitsPerBuyUnit;
    final per = line.source.buyUnit;
    if (amount == null || per == null || line.unit != line.source.unit) {
      return null;
    }
    final factor = _sameMeasureFactor(supply.buyUnit, per);
    return factor == null ? null : factor * amount;
  }

  /// Factor exacto entre unidades de una misma medida (peso con peso, volumen
  /// con volumen). No usa tazas ni cucharadas: dependen del insumo.
  static double? _sameMeasureFactor(String from, String to) {
    if (from == to) return 1;
    if (!PackageOffer.units.contains(from)) return null;
    return PackageOffer(content: 1, unit: from).quantityIn(to);
  }

  /// Respuesta probable a «1 unidad de compra = ? unidades de receta».
  double? suggestedEquivalence(ReviewLine line) {
    final supply = supplyOf(line);
    final unit = line.unit;
    if (supply == null || unit == null) return null;
    final inherited = _inheritedEquivalence(line, supply);
    if (inherited != null) return inherited;
    for (final MapEntry(:key, :value) in _conversionsOf(supply.key).entries) {
      final factor = _sameMeasureFactor(key, unit);
      if (factor != null && value > 0) return value * factor;
    }
    return null;
  }

  /// Equivalencia respondida en esta revisión para la unidad de [line].
  double? answeredEquivalence(ReviewLine line) =>
      _addedConversions[line.supplyKey]?[line.unit];

  /// Medidas por unidad de compra si quien mandó la receta mide distinto. Manda
  /// la propia: cambiarla alteraría el costo de las demás recetas.
  ({double mine, double theirs})? measureDifference(ReviewLine line) {
    final supply = supplyOf(line);
    final factor = _factorOf(line);
    if (supply == null || supply.isNew || factor == null) return null;
    final theirs = _inheritedEquivalence(line, supply);
    if (theirs == null) return null;
    final mine = 1 / factor;
    return (theirs - mine).abs() / mine > 0.05
        ? (mine: mine, theirs: theirs)
        : null;
  }

  /// Unidad de compra para crear el insumo: la de quien mandó la receta o la que
  /// corresponda a la unidad usada, evitando g, ml y oz (ver [PackageOffer]).
  String defaultBuyUnit(ReviewLine line) {
    for (final unit in [line.source.buyUnit, line.unit]) {
      if (unit != null && UnitConverter.buyUnits.contains(unit)) {
        return PackageOffer(unit: unit).storageUnit;
      }
    }
    return 'lb';
  }

  void _update(int lineId, ReviewLine Function(ReviewLine line) change) {
    final index = _lines.indexWhere((l) => l.id == lineId);
    if (index >= 0) _lines[index] = change(_lines[index]);
  }

  void setQuantity(int lineId, double quantity) {
    if (!quantity.isFinite || quantity <= 0) return;
    _update(lineId, (l) => l._with(quantity: quantity));
  }

  void setUnit(int lineId, String unit) {
    _update(lineId, (l) => l._with(unit: unit));
    final line = _lines.firstWhere((l) => l.id == lineId);
    final supply = supplyOf(line);
    if (supply == null || !supply.buyUnitIsGuess || _factorOf(line) != null) {
      return;
    }
    // La unidad de compra era una suposición: sigue a la que se acaba de decir.
    _addedConversions.remove(supply.key);
    _supplies[supply.key] = ReviewSupply(
      key: supply.key,
      name: supply.name,
      buyUnit: defaultBuyUnit(line),
      priceCup: supply.priceCup,
      isNew: true,
      toBuy: supply.toBuy,
      buyUnitIsGuess: true,
    );
  }

  /// Usa un insumo propio, o uno nuevo ya agregado en esta revisión.
  void assign(int lineId, String supplyKey) {
    final supply = _supplies[supplyKey];
    if (supply == null) return;
    _update(lineId, (line) {
      if (supply.isNew) {
        final inherited = _inheritedEquivalence(line, supply);
        if (inherited != null) {
          _addedConversions
              .putIfAbsent(supplyKey, () => {})
              .putIfAbsent(line.unit!, () => inherited);
        }
      }
      return line._with(supplyKey: supplyKey);
    });
  }

  /// Ninguno de los parecidos es: queda como que le falta.
  void rejectCandidates(int lineId) =>
      _update(lineId, (l) => l._with(candidateKeys: const []));

  /// Guarda «1 unidad de compra = [unitsPerBuyUnit] de la unidad usada». No
  /// cambia un insumo propio que ya se podía pasar.
  void setEquivalence(int lineId, double unitsPerBuyUnit) {
    if (!unitsPerBuyUnit.isFinite || unitsPerBuyUnit <= 0) return;
    final line = _lines.firstWhere((l) => l.id == lineId);
    final supply = supplyOf(line);
    final unit = line.unit;
    if (supply == null || unit == null) return;
    final alreadyKnown = SupplyCostMath.isConvertible(
      recipeUnit: unit,
      buyUnit: supply.buyUnit,
      customConversions: _ownConversions[supply.key],
    );
    if (alreadyKnown && !supply.isNew) return;
    _addedConversions.putIfAbsent(supply.key, () => {})[unit] = unitsPerBuyUnit;
  }

  /// Agrega un insumo nuevo y lo usa también en las demás líneas que faltan con
  /// el mismo nombre. Si ya hay uno que se llama así, usa ese; si es el que creó
  /// esta misma línea, lo reemplaza.
  void addNew(
    int lineId, {
    required String name,
    required String buyUnit,
    int priceCup = 0,
    required bool toBuy,
  }) {
    final line = _lines.firstWhere((l) => l.id == lineId);
    final sameName = supplies
        .where(
          (s) =>
              SupplyMatcher.isSameName(s.name, name) &&
              !(s.isNew && s.key == line.supplyKey && !isShared(line)),
        )
        .toList();
    if (sameName.length == 1) {
      assign(lineId, sameName.single.key);
      return;
    }
    final key = 'new_${_newCount++}';
    _supplies[key] = ReviewSupply(
      key: key,
      name: name.trim(),
      buyUnit: buyUnit,
      priceCup: priceCup,
      isNew: true,
      toBuy: toBuy,
      // Con precio, la unidad es la de ese precio y ya no se cambia sola.
      buyUnitIsGuess:
          line.unit == null && priceCup == 0 && buyUnit == defaultBuyUnit(line),
    );
    assign(lineId, key);
    for (final other in lines) {
      if (stateOf(other) == ImportLineState.missing &&
          SupplyMatcher.isSameName(other.source.name, line.source.name)) {
        assign(other.id, key);
      }
    }
  }

  /// Anota para comprar todo lo que falta, con su nombre tal como vino.
  void addAllMissing() {
    for (final id in [for (final l in _lines) l.id]) {
      final line = _lines.firstWhere((l) => l.id == id);
      if (stateOf(line) != ImportLineState.missing) continue;
      addNew(
        id,
        name: line.source.name,
        buyUnit: defaultBuyUnit(line),
        toBuy: true,
      );
    }
  }

  (ReviewLine, int)? remove(int lineId) {
    final index = _lines.indexWhere((l) => l.id == lineId);
    return index < 0 ? null : (_lines.removeAt(index), index);
  }

  void restore(ReviewLine line, int index) =>
      _lines.insert(index.clamp(0, _lines.length), line);

  /// Junta las decisiones para guardarlas. Solo es válido si [isReady].
  RecipeImportDraft buildDraft({
    ProductDraft? newProduct,
    String? photoPath,
    String productId = '',
    required String title,
    required int expectedYield,
    required List<RecipeStage> stages,
    String? preparationNotes,
    String? sourceUrl,
    int? workMinutes,
  }) {
    if (!isReady) throw StateError('Quedan ingredientes por resolver');
    final used = {for (final line in _lines) line.supplyKey!};

    List<SupplyConversionDraft> conversionsFor(String key) => [
      for (final MapEntry(key: unit, :value)
          in (_addedConversions[key] ?? const <String, double>{}).entries)
        if (_lines.any((l) => l.supplyKey == key && l.unit == unit))
          SupplyConversionDraft(recipeUnit: unit, unitsPerBuyUnit: value),
    ];

    return RecipeImportDraft(
      newProduct: newProduct,
      photoPath: photoPath,
      version: RecipeVersionDraft(
        productId: productId,
        title: title,
        expectedYield: expectedYield,
        ingredients: [for (final key in used) _mergedIngredient(key)],
        stages: stages,
        preparationNotes: preparationNotes,
        sourceUrl: sourceUrl,
        workMinutes: workMinutes,
      ),
      newSupplies: {
        for (final key in used)
          if (_supplies[key]! case final supply when supply.isNew)
            key: SupplyDraft(
              name: supply.name,
              buyUnit: supply.buyUnit,
              priceCup: supply.priceCup,
              conversions: conversionsFor(key),
              minStock: supply.toBuy ? neededInBuyUnit(key) : 0,
            ),
      },
      newConversions: {
        for (final key in used)
          if (!_supplies[key]!.isNew && conversionsFor(key).isNotEmpty)
            key: conversionsFor(key),
      },
    );
  }

  /// Una sola línea por insumo: las pantallas de almacén y de hornear miran
  /// cada línea por separado y con dos dirían que alcanza cuando no.
  DraftVersionIngredient _mergedIngredient(String key) {
    final same = _lines.where((l) => l.supplyKey == key).toList();
    final unit = same.first.unit!;
    final quantity = same.every((l) => l.unit == unit)
        ? same.fold(0.0, (sum, l) => sum + l.quantity!)
        : neededInBuyUnit(key) / _factorOf(same.first)!;
    return DraftVersionIngredient(
      supplyId: key,
      quantity: quantity,
      unit: unit,
    );
  }
}
