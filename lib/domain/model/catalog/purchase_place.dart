import 'package:recetas/domain/model/catalog/cost_calculator.dart';
import 'package:recetas/domain/model/catalog/package_offer.dart';
import 'package:recetas/domain/model/catalog/supply.dart';
import 'package:recetas/domain/model/catalog/supply_matcher.dart';

/// Sitio donde se compró, listo para guardar: como se escribió la primera vez
/// si ya está en [known] con otras mayúsculas, acentos o espacios; `null` si no
/// se escribió nada. No confundir con los puntos de venta («Lugares»).
String? purchasePlaceName(String? typed, Iterable<String> known) {
  final clean = (typed ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final key = plainText(clean);
  if (key.isEmpty) return null;
  return known.where((name) => plainText(name) == key).firstOrNull ?? clean;
}

/// Lo último que costó un insumo en un sitio.
class PlacePrice {
  const PlacePrice({
    required this.place,
    required this.unitPriceCup,
    required this.daysAgo,
  });

  final String place;

  /// Exacto, por la unidad con que se compra hoy el insumo.
  final double unitPriceCup;

  /// Días de calendario desde esa compra; 0 es hoy.
  final int daysAgo;

  /// Lo bastante reciente para compararlo con los demás.
  bool get isCurrent => daysAgo <= PlaceComparison.currentDays;
}

/// Compara el último precio de un insumo en cada sitio donde se compró.
///
/// Los precios suben de un mes a otro: solo los de los últimos [currentDays]
/// días compiten entre sí. Los más viejos se muestran al final con su fecha,
/// pero ni ganan ni cuentan para la diferencia.
class PlaceComparison {
  const PlaceComparison._(this.places);

  factory PlaceComparison.of({
    required Iterable<SupplyPurchaseRecord> purchases,
    required String buyUnit,
    required DateTime now,
    Map<String, double> conversions = const {},
  }) {
    final newestFirst = purchases.toList()
      ..sort((a, b) => b.purchasedAt.compareTo(a.purchasedAt));
    final latest = <String, PlacePrice>{};
    for (final purchase in newestFirst) {
      final place = purchase.place;
      // La unidad de compra pudo cambiar después: cada compra se pasa a la de
      // hoy y, si no se sabe cómo, no se compara.
      if (place == null ||
          purchase.quantity <= 0 ||
          !SupplyCostMath.isConvertible(
            recipeUnit: purchase.unit,
            buyUnit: buyUnit,
            customConversions: conversions,
          )) {
        continue;
      }
      latest.putIfAbsent(
        plainText(place),
        () => PlacePrice(
          place: place,
          unitPriceCup:
              purchase.totalPaidCup /
              SupplyCostMath.quantityInBuyUnit(
                quantity: purchase.quantity,
                recipeUnit: purchase.unit,
                buyUnit: buyUnit,
                customConversions: conversions,
              ),
          daysAgo: _calendarDays(purchase.purchasedAt, now),
        ),
      );
    }
    final prices = latest.values.toList();
    return PlaceComparison._([
      ...prices.where((p) => p.isCurrent).toList()
        ..sort((a, b) => a.unitPriceCup.compareTo(b.unitPriceCup)),
      ...prices.where((p) => !p.isCurrent).toList()
        ..sort((a, b) => a.daysAgo.compareTo(b.daysAgo)),
    ]);
  }

  /// Días durante los que un precio sirve para comparar.
  static const int currentDays = 30;

  static int _calendarDays(DateTime from, DateTime to) {
    final days = DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
    // El reloj del teléfono pudo atrasarse.
    return days < 0 ? 0 : days;
  }

  /// Primero los recientes, del más barato al más caro; luego los viejos.
  final List<PlacePrice> places;

  bool get canCompare => places.length >= 2;

  PlacePrice? get _mostExpensive => places.where((p) => p.isCurrent).lastOrNull;

  /// El más barato de los recientes, si hay otro reciente que salga más caro.
  PlacePrice? get cheapest {
    final first = places.firstOrNull;
    return first != null && savingOf(first) != null ? first : null;
  }

  /// CUP por unidad que se ahorra en [price] frente al más caro de los
  /// recientes; `null` si es viejo o sale casi igual.
  double? savingOf(PlacePrice price) {
    final highest = _mostExpensive?.unitPriceCup;
    if (highest == null ||
        !price.isCurrent ||
        OfferComparison.isTie(price.unitPriceCup, highest)) {
      return null;
    }
    return highest - price.unitPriceCup;
  }
}
