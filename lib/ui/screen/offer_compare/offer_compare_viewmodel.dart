import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel del comparador de ofertas. No guarda nada: solo ayuda a decidir.
class OfferCompareViewModel extends BaseViewModel with NavigatorMixin {
  PackageOffer _offerA = const PackageOffer(unit: 'ml');
  PackageOffer _offerB = const PackageOffer(unit: 'ml');

  PackageOffer get offerA => _offerA;
  PackageOffer get offerB => _offerB;

  OfferComparison? get comparison => OfferComparison.of(_offerA, _offerB);
  bool get areComparable => _offerA.isComparableWith(_offerB);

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

  void close() => navigationService.back();
}
