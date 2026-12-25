import 'package:recetas/domain/model/catalog/cost_calculator.dart';

/// Compra u oferta por envases: cuántos son, cuánto trae cada uno y el total
/// que se paga por todos juntos.
class PackageOffer {
  const PackageOffer({
    this.count = 1,
    this.content = 0,
    required this.unit,
    this.totalCup = 0,
  });

  final int count;
  final double content;
  final String unit;
  final int totalCup;

  /// Unidad común de cada medida (volumen, peso o conteo) por unidad de envase.
  static const Map<String, String> _baseUnits = {
    'ml': 'L',
    'L': 'L',
    'g': 'kg',
    'kg': 'kg',
    'lb': 'kg',
    'oz': 'kg',
    'u': 'u',
  };

  /// Unidades en las que se puede escribir el contenido de un envase.
  static List<String> get units => _baseUnits.keys.toList();

  /// Unidades de envase convertibles a [buyUnit]: las de su misma medida o las
  /// que tienen equivalencia propia en [customConversions].
  static List<String> unitsFor(
    String buyUnit, [
    Map<String, double> customConversions = const {},
  ]) {
    final base = _baseUnits[buyUnit];
    return units
        .where(
          (u) =>
              (base != null && _baseUnits[u] == base) ||
              (customConversions[u] ?? 0) > 0,
        )
        .toList();
  }

  String get baseUnit => _baseUnits[unit]!;

  /// Unidad con la que se guarda un insumo nuevo. Se evitan ml, g y oz porque
  /// el precio es un entero en CUP y por unidades tan chicas se deformaría.
  String get storageUnit => switch (unit) {
    'ml' => 'L',
    'g' => 'kg',
    'oz' => 'lb',
    _ => unit,
  };

  bool get isComplete => count > 0 && content > 0 && totalCup > 0;

  bool isComparableWith(PackageOffer other) => baseUnit == other.baseUnit;

  /// Contenido total en [buyUnit], o `null` si no hay conversión conocida.
  double? quantityIn(
    String buyUnit, [
    Map<String, double> customConversions = const {},
  ]) {
    if (!unitsFor(buyUnit, customConversions).contains(unit)) return null;
    return SupplyCostMath.quantityInBuyUnit(
      quantity: count * content,
      recipeUnit: unit,
      buyUnit: buyUnit,
      customConversions: customConversions,
    );
  }

  /// Precio exacto (sin redondear) por [buyUnit], o `null` si no se puede sacar.
  double? pricePer(
    String buyUnit, [
    Map<String, double> customConversions = const {},
  ]) {
    if (!isComplete) return null;
    final quantity = quantityIn(buyUnit, customConversions);
    return quantity == null ? null : totalCup / quantity;
  }

  /// Precio en CUP enteros, tal como se guarda en el insumo.
  int? roundedPricePer(
    String buyUnit, [
    Map<String, double> customConversions = const {},
  ]) => pricePer(buyUnit, customConversions)?.round();

  /// Indica si guardar el precio en CUP enteros lo desvía más de 1 %.
  bool losesPrecisionIn(
    String buyUnit, [
    Map<String, double> customConversions = const {},
  ]) {
    final exact = pricePer(buyUnit, customConversions);
    return exact != null && (exact.round() - exact).abs() / exact > 0.01;
  }

  PackageOffer copyWith({
    int? count,
    double? content,
    String? unit,
    int? totalCup,
  }) => PackageOffer(
    count: count ?? this.count,
    content: content ?? this.content,
    unit: unit ?? this.unit,
    totalCup: totalCup ?? this.totalCup,
  );
}

enum OfferWinner { a, b, tie }

/// Resultado de comparar dos ofertas por el precio de una misma unidad.
class OfferComparison {
  const OfferComparison._({
    required this.unit,
    required this.priceA,
    required this.priceB,
  });

  /// Diferencia relativa por debajo de la cual las ofertas salen casi igual.
  static const double _tieThreshold = 0.005;

  final String unit;
  final double priceA;
  final double priceB;

  /// Devuelve `null` si falta algún dato o las medidas no son comparables.
  static OfferComparison? of(PackageOffer a, PackageOffer b) {
    if (!a.isComparableWith(b)) return null;
    final unit = a.storageUnit == b.storageUnit ? a.storageUnit : a.baseUnit;
    final priceA = a.pricePer(unit);
    final priceB = b.pricePer(unit);
    if (priceA == null || priceB == null) return null;
    return OfferComparison._(unit: unit, priceA: priceA, priceB: priceB);
  }

  static double _relativeDifference(double a, double b) =>
      a == b ? 0 : (a - b).abs() / (a > b ? a : b);

  /// Indica si dos precios de la misma unidad salen casi igual.
  static bool isTie(double a, double b) =>
      _relativeDifference(a, b) < _tieThreshold;

  OfferWinner get winner {
    if (isTie(priceA, priceB)) return OfferWinner.tie;
    return priceA < priceB ? OfferWinner.a : OfferWinner.b;
  }

  /// Cuánto más barata sale la ganadora respecto de la otra, en %.
  int get percentCheaper => (_relativeDifference(priceA, priceB) * 100).round();
}
