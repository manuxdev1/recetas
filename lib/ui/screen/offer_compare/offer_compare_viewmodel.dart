import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel del comparador de ofertas. No guarda la comparación: ayuda a
/// decidir y lleva la oferta ganadora a «Compré».
class OfferCompareViewModel extends BaseViewModel with NavigatorMixin {
  OfferCompareViewModel(this._catalogRepository);

  final CatalogRepository _catalogRepository;

  PackageOffer _offerA = const PackageOffer(unit: 'ml');
  PackageOffer _offerB = const PackageOffer(unit: 'ml');

  PackageOffer get offerA => _offerA;
  PackageOffer get offerB => _offerB;

  OfferComparison? get comparison => OfferComparison.of(_offerA, _offerB);
  bool get areComparable => _offerA.isComparableWith(_offerB);

  /// La oferta que conviene; `null` si falta algo o salen casi igual.
  PackageOffer? get winningOffer => switch (comparison?.winner) {
    OfferWinner.a => _offerA,
    OfferWinner.b => _offerB,
    _ => null,
  };

  void setOfferA(PackageOffer next) {
    // Mientras B siga sin contenido copia la unidad de A, que suele ser la misma.
    if (next.unit != _offerA.unit && _offerB.content == 0) {
      _offerB = _offerB.copyWith(unit: next.unit);
    }
    _offerA = next;
    notifyListeners();
  }

  void setOfferB(PackageOffer next) {
    _offerB = next;
    notifyListeners();
  }

  Future<List<Supply>> loadSupplies() => _catalogRepository.getAllSupplies();

  Future<Supply> createSupply({
    required String name,
    required String buyUnit,
    required int initialPriceCup,
  }) => _catalogRepository.createSupply(
    name: name,
    buyUnit: buyUnit,
    initialPriceCup: initialPriceCup,
  );

  /// Cuánto trae [offer] en la unidad con que se compra [supply]; `null` si no
  /// se sabe pasar y hay que preguntarlo.
  Future<double?> quantityFor(Supply supply, PackageOffer offer) async {
    final conversions = await _catalogRepository.getConversionsBySupplyIds([
      supply.id,
    ]);
    return offer.quantityIn(supply.buyUnit, conversions[supply.id] ?? const {});
  }

  void openPurchase({
    required Supply supply,
    required double quantity,
    required int totalCup,
  }) => navigationService.navigateToQuickPurchaseView(
    initialSupplyId: supply.id,
    initialQuantity: quantity,
    initialTotalCup: totalCup,
  );

  void close() => navigationService.back();
}
