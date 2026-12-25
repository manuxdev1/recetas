import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/catalog/models.dart';

void main() {
  const oil = PackageOffer(count: 1, content: 800, unit: 'ml', totalCup: 900);

  group('PackageOffer', () {
    test('pomo de 800 ml a 900 CUP sale a 1.125 CUP por L', () {
      expect(oil.storageUnit, 'L');
      expect(oil.quantityIn('L'), closeTo(0.8, 1e-9));
      expect(oil.pricePer('L'), closeTo(1125, 1e-9));
      expect(oil.roundedPricePer('L'), 1125);
      expect(oil.losesPrecisionIn('L'), isFalse);
    });

    test('avisa cuando el precio entero por ml perdería precisión', () {
      expect(oil.pricePer('ml'), closeTo(1.125, 1e-9));
      expect(oil.roundedPricePer('ml'), 1);
      expect(oil.losesPrecisionIn('ml'), isTrue);
    });

    test('reparte el total entre todos los envases', () {
      const offer = PackageOffer(
        count: 20,
        content: 800,
        unit: 'ml',
        totalCup: 16000,
      );
      expect(offer.quantityIn('L'), closeTo(16, 1e-9));
      expect(offer.roundedPricePer('L'), 1000);
    });

    test('elige una unidad de guardado cómoda para insumos nuevos', () {
      String storage(String unit) =>
          PackageOffer(content: 1, unit: unit, totalCup: 1).storageUnit;
      expect(storage('ml'), 'L');
      expect(storage('g'), 'kg');
      expect(storage('oz'), 'lb');
      expect(storage('u'), 'u');
    });

    test('no convierte entre peso y volumen sin equivalencia propia', () {
      expect(oil.quantityIn('kg'), isNull);
      expect(oil.pricePer('kg'), isNull);
      expect(oil.quantityIn('kg', {'ml': 1000}), closeTo(0.8, 1e-9));
    });

    test('botella y paquete solo aceptan unidades con equivalencia propia', () {
      expect(PackageOffer.unitsFor('paquete'), isEmpty);
      expect(PackageOffer.unitsFor('botella'), isEmpty);
      expect(PackageOffer.unitsFor('botella', {'ml': 800}), ['ml']);
      expect(oil.quantityIn('botella', {'ml': 800}), closeTo(1, 1e-9));
      expect(PackageOffer.unitsFor('L'), ['ml', 'L']);
    });

    test('datos incompletos no dan precio', () {
      const empty = PackageOffer(unit: 'ml');
      expect(empty.isComplete, isFalse);
      expect(empty.pricePer('L'), isNull);
    });
  });

  group('OfferComparison', () {
    test('gana la oferta con menor precio por litro, no el total menor', () {
      const a = PackageOffer(
        count: 20,
        content: 800,
        unit: 'ml',
        totalCup: 16000,
      );
      const b = PackageOffer(
        count: 15,
        content: 900,
        unit: 'ml',
        totalCup: 14850,
      );
      final result = OfferComparison.of(a, b)!;
      expect(result.unit, 'L');
      expect(result.priceA, closeTo(1000, 1e-9));
      expect(result.priceB, closeTo(1100, 1e-9));
      expect(result.winner, OfferWinner.a);
      expect(result.percentCheaper, 9);
    });

    test('compara unidades distintas de la misma medida', () {
      const kg = PackageOffer(content: 1, unit: 'kg', totalCup: 1000);
      const lb = PackageOffer(content: 1, unit: 'lb', totalCup: 400);
      final result = OfferComparison.of(kg, lb)!;
      expect(result.unit, 'kg');
      expect(result.winner, OfferWinner.b);
    });

    test('menos de 0,5 % de diferencia es un empate', () {
      const a = PackageOffer(content: 1, unit: 'L', totalCup: 1000);
      const b = PackageOffer(content: 1000, unit: 'ml', totalCup: 1004);
      expect(OfferComparison.of(a, b)!.winner, OfferWinner.tie);
    });

    test('no compara peso con volumen ni ofertas incompletas', () {
      const flour = PackageOffer(content: 1, unit: 'kg', totalCup: 900);
      expect(OfferComparison.of(oil, flour), isNull);
      expect(oil.isComparableWith(flour), isFalse);
      expect(OfferComparison.of(oil, const PackageOffer(unit: 'ml')), isNull);
    });
  });
}
