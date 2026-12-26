import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// línea → lista de (cantidad, unidad, nombre)
const Map<String, List<(double?, String?, String)>> _cases = {
  // Enteros y unidades
  '250 g de harina': [(250, 'g', 'Harina')],
  '250gr harina': [(250, 'g', 'Harina')],
  '250 grs. de harina de trigo': [(250, 'g', 'Harina de trigo')],
  '20 gramos de Quinoa ': [(20, 'g', 'Quinoa')],
  '1 kg de azúcar': [(1, 'kg', 'Azúcar')],
  '2 kilos de papas': [(2, 'kg', 'Papas')],
  '1 kilo y medio de harina': [(1.5, 'kg', 'Harina')],
  '200 ml de leche': [(200, 'ml', 'Leche')],
  '100 cc de aceite': [(100, 'ml', 'Aceite')],
  '25 cl de nata': [(250, 'ml', 'Nata')],
  '2 dl de agua': [(200, 'ml', 'Agua')],
  '1 litro de leche': [(1, 'L', 'Leche')],
  '1 l. de leche': [(1, 'L', 'Leche')],
  '8 oz de queso crema': [(8, 'oz', 'Queso crema')],
  '2 libras de harina': [(2, 'lb', 'Harina')],
  '1/2 lb harina': [(0.5, 'lb', 'Harina')],
  '2 tazas de azúcar': [(2, 'taza', 'Azúcar')],
  '3 cdas de miel': [(3, 'cda', 'Miel')],
  '1 cucharada sopera de zumo de naranja': [(1, 'cda', 'Zumo de naranja')],
  '2 cucharadas colmadas de cacao': [(2, 'cda', 'Cacao')],
  '1 botella de ron': [(1, 'botella', 'Ron')],
  '2 paquetes de galletas': [(2, 'paquete', 'Galletas')],
  '3 cucharaditas de vainilla': [(1, 'cda', 'Vainilla')],
  '1 cdta. de sal': [(1 / 3, 'cda', 'Sal')],
  '1 cdita de canela': [(1 / 3, 'cda', 'Canela')],
  '1 cucharadita de café instantáneo': [(1 / 3, 'cda', 'Café instantáneo')],
  '1 cucharadita de café de canela': [(1 / 3, 'cda', 'Canela')],
  '½ cucharada postre de Canela molida': [(1 / 3, 'cda', 'Canela molida')],
  '3 cucharadas de postre de Coco rallado': [(2, 'cda', 'Coco rallado')],
  '2 cucharas de azúcar': [(2, 'cda', 'Azúcar')],
  // Como se escribe en Wikilibros
  '1 cuarto de kilo de almendras': [(0.25, 'kg', 'Almendras')],
  '3 cuartos de litro de leche': [(0.75, 'L', 'Leche')],
  '1 cucharadita de sal, 20 g, (opcional)': [(20, 'g', 'Sal')],
  '1 cucharada de azúcar, unos 15 g': [(15, 'g', 'Azúcar')],
  '2 sobres de levadura, 16 g': [(2, null, 'Levadura')],
  '1 cebolla, 100 g': [(1, 'u', 'Cebolla')],
  'Harina de trigo 1.000 g (1 kg).': [(1000, 'g', 'Harina de trigo')],
  'Harina 250 g (2 tazas).': [(250, 'g', 'Harina')],
  'Levadura fresca 20 g o media cucharadita de levadura seca': [
    (20, 'g', 'Levadura fresca'),
  ],
  '8 gaseosas (4+4)': [(8, 'u', 'Gaseosas')],
  '1 bote de leche (como el otro, ½ litro más o menos)': [(1, null, 'Leche')],
  '10 g aprox. de levadura': [(10, 'g', 'Levadura')],
  'cantidad necesaria de sal': [(null, null, 'Sal')],
  'C/s de harina': [(null, null, 'Harina')],
  'cantidad necesaria Aceite': [(null, null, 'Aceite')],
  'opcional Chile guajillo': [(null, null, 'Chile guajillo')],
  '150 ml de leche (puede ser vegetal) y, según los gustos, a veces no': [
    (150, 'ml', 'Leche'),
  ],
  // Unidades sueltas
  '3 huevos': [(3, 'u', 'Huevos')],
  '1 huevo grande': [(1, 'u', 'Huevo grande')],
  '½ unidad de Naranja': [(0.5, 'u', 'Naranja')],
  '4 uds de manzana': [(4, 'u', 'Manzana')],
  'dos huevos': [(2, 'u', 'Huevos')],
  '1 docena de huevos': [(12, 'u', 'Huevos')],
  'media docena de huevos': [(6, 'u', 'Huevos')],
  'un par de huevos': [(2, 'u', 'Huevos')],
  '3 huevos (150 g)': [(3, 'u', 'Huevos')],
  // Fracciones, decimales y miles
  '1/2 taza de leche': [(0.5, 'taza', 'Leche')],
  '1/4 de taza de aceite': [(0.25, 'taza', 'Aceite')],
  '1 1/2 tazas de azúcar': [(1.5, 'taza', 'Azúcar')],
  '1½ taza de azúcar': [(1.5, 'taza', 'Azúcar')],
  '1 y 1/2 taza de azúcar': [(1.5, 'taza', 'Azúcar')],
  '1 taza y media de harina': [(1.5, 'taza', 'Harina')],
  'taza y media de harina': [(1.5, 'taza', 'Harina')],
  '1⁄2 taza de maicena': [(0.5, 'taza', 'Maicena')],
  '¾ de taza de agua': [(0.75, 'taza', 'Agua')],
  '0,5 kg de manteca': [(0.5, 'kg', 'Manteca')],
  '0.5 kg de manteca': [(0.5, 'kg', 'Manteca')],
  '1.000 g de harina': [(1000, 'g', 'Harina')],
  '1,000 g de harina': [(1000, 'g', 'Harina')],
  '1.500 kg de harina': [(1.5, 'kg', 'Harina')],
  '0,125 kg de cacao': [(0.125, 'kg', 'Cacao')],
  'una taza de coco': [(1, 'taza', 'Coco')],
  'media libra de mantequilla': [(0.5, 'lb', 'Mantequilla')],
  'medio kilo de azúcar': [(0.5, 'kg', 'Azúcar')],
  'un cuarto de kilo de almendras': [(0.25, 'kg', 'Almendras')],
  'tres cuartos de taza de leche': [(0.75, 'taza', 'Leche')],
  'cuarto de libra de queso': [(0.25, 'lb', 'Queso')],
  // Rangos y aproximados: el mayor, para no quedarse corto de costo
  '2-3 huevos': [(3, 'u', 'Huevos')],
  '2 o 3 huevos': [(3, 'u', 'Huevos')],
  'entre 2 y 3 huevos': [(3, 'u', 'Huevos')],
  '200/250 g de harina': [(250, 'g', 'Harina')],
  '250 g - 300 g de harina': [(300, 'g', 'Harina')],
  'unos 200 g de nueces': [(200, 'g', 'Nueces')],
  'Aprox. 200 g de nueces': [(200, 'g', 'Nueces')],
  // Dos medidas: gana el peso
  '2 tazas (250 g) de harina': [(250, 'g', 'Harina')],
  '250 g (2 tazas) de harina': [(250, 'g', 'Harina')],
  '2 tazas o 250 g de harina': [(250, 'g', 'Harina')],
  '1 lata de leche condensada (397 g)': [(397, 'g', 'Leche condensada')],
  '2 latas de 397 g de leche condensada': [(794, 'g', 'Leche condensada')],
  '1 sobre (16 g) de levadura': [(16, 'g', 'Levadura')],
  '1 taza y 2 cucharadas de harina': [(1.125, 'taza', 'Harina')],
  '100 g de azúcar + 50 g para decorar': [(150, 'g', 'Azúcar')],
  // Suman cosas que no se pueden sumar: se pregunta
  '100 g de azúcar + 1 taza para decorar': [(null, null, 'Azúcar')],
  // Cantidad detrás
  'harina: 250 g': [(250, 'g', 'Harina')],
  'harina 250 g': [(250, 'g', 'Harina')],
  'Harina - 250 g': [(250, 'g', 'Harina')],
  'Harina ........ 250g': [(250, 'g', 'Harina')],
  'Leche (200 ml)': [(200, 'ml', 'Leche')],
  'Huevos: 3': [(3, 'u', 'Huevos')],
  'Huevos x 3': [(3, 'u', 'Huevos')],
  'huevos 3': [(3, 'u', 'Huevos')],
  'Huevos: 3 grandes': [(3, 'u', 'Huevos')],
  'Harina 2 tazas, tamizada': [(2, 'taza', 'Harina')],
  'Harina 0000 500 g': [(500, 'g', 'Harina 0000')],
  'Harina tipo 55': [(null, null, 'Harina tipo 55')],
  // Sin cantidad: no se inventa
  'sal al gusto': [(null, null, 'Sal')],
  'una pizca de sal': [(null, null, 'Sal')],
  '1 pizca de Sal': [(null, null, 'Sal')],
  'Un chorrito de anís': [(null, null, 'Anís')],
  'unas gotas de vainilla': [(null, null, 'Vainilla')],
  'Más azúcar glas para decorar': [(null, null, 'Azúcar glas')],
  'Canela: al gusto': [(null, null, 'Canela')],
  'Sal: una pizca': [(null, null, 'Sal')],
  'Sal una pizca': [(null, null, 'Sal')],
  '1 de azúcar': [(1, null, 'Azúcar')],
  'Azúcar, 1 taza': [(1, 'taza', 'Azúcar')],
  'Vainilla (opcional)': [(null, null, 'Vainilla')],
  'Polvo para hornear': [(null, null, 'Polvo para hornear')],
  // Envases que la app no conoce: se pregunta la unidad
  '1 lata de leche condensada': [(1, null, 'Leche condensada')],
  '2 latas (397 g) de leche condensada': [(2, null, 'Leche condensada')],
  '1 vaso de leche': [(1, null, 'Leche')],
  '250 harina': [(250, null, 'Harina')],
  // Varios en un renglón
  'harina, azúcar y sal': [
    (null, null, 'Harina'),
    (null, null, 'Azúcar'),
    (null, null, 'Sal'),
  ],
  'Harina y azúcar glas para espolvorear.': [
    (null, null, 'Harina'),
    (null, null, 'Azúcar glas'),
  ],
  '180 g de azúcar glass y un poco más para espolvorear': [
    (180, 'g', 'Azúcar glass'),
  ],
  '200 g de manteca a temperatura ambiente': [(200, 'g', 'Manteca')],
  'Sal Una pizca': [(null, null, 'Sal')],
  'Huevos 2 Unidades': [(2, 'u', 'Huevos')],
  'Sal y pimienta al gusto': [(null, null, 'Sal'), (null, null, 'Pimienta')],
  '250 g de harina y 100 g de azúcar': [
    (250, 'g', 'Harina'),
    (100, 'g', 'Azúcar'),
  ],
  '3 huevos + 1 yema': [(3, 'u', 'Huevos'), (1, 'u', 'Yema')],
  // Adornos del texto
  '• 250 g de harina': [(250, 'g', 'Harina')],
  '- 3 huevos': [(3, 'u', 'Huevos')],
  '🥚 3 huevos': [(3, 'u', 'Huevos')],
  '✅ *250 g* de harina': [(250, 'g', 'Harina')],
  '1. 200 g de azúcar': [(200, 'g', 'Azúcar')],
  '2) 3 huevos': [(3, 'u', 'Huevos')],
  '100 g de mantequilla, a temperatura ambiente': [(100, 'g', 'Mantequilla')],
  '80 g de azúcar glas —admite hasta 100 g si os gustan más dulces—': [
    (80, 'g', 'Azúcar glas'),
  ],
  'Ralladura de 1 limón': [(1, 'u', 'Limón')],
  'El jugo de 2 limones': [(2, 'u', 'Limones')],
  'Ralladura de limón': [(null, null, 'Ralladura de limón')],
  // Títulos y cosas que no son ingredientes
  'Para la masa:': [],
  'Para rebozar': [],
  'Cobertura:': [],
  '': [],
  '250 g': [],
  '***': [],
  'Para la masa: 250 g de harina': [(250, 'g', 'Harina')],
  // Números imposibles
  '1/0 taza de sal': [(null, 'taza', 'Sal')],
  '0 g de sal': [(null, 'g', 'Sal')],
  '99999999999 g de sal': [(null, 'g', 'Sal')],
};

void main() {
  for (final MapEntry(:key, :value) in _cases.entries) {
    test('«$key»', () {
      final parsed = IngredientLineParser.parse(key);
      expect(
        [for (final i in parsed) (i.quantity, i.unit, i.name)],
        [
          for (final (quantity, unit, name) in value)
            (quantity == null ? isNull : closeTo(quantity, 1e-9), unit, name),
        ].map(_matches),
      );
      for (final i in parsed) {
        expect(i.unit, anyOf(isNull, isIn(UnitConverter.recipeUnits)));
        expect(i.originalText, isNotEmpty);
        expect(i.buyUnit, isNull);
      }
    });
  }

  test('marca lo que no quedó tal cual para enseñar el original', () {
    bool interpreted(String line) =>
        IngredientLineParser.parse(line).single.isInterpreted;
    for (final line in [
      '1 cdta de sal',
      '2-3 huevos',
      '2 tazas (250 g) de harina',
      '100 g de azúcar + 50 g para decorar',
      '25 cl de nata',
      '1 docena de huevos',
    ]) {
      expect(interpreted(line), isTrue, reason: line);
    }
    for (final line in ['250 g de harina', '3 huevos', '1 1/2 taza de miel']) {
      expect(interpreted(line), isFalse, reason: line);
    }
    expect(
      IngredientLineParser.parse('• 1 cdta de sal').single.originalText,
      '1 cdta de sal',
    );
  });

  test('textos enormes o raros no traban ni fallan', () {
    final watch = Stopwatch()..start();
    for (final text in [
      '1/' * 20000,
      '( ' * 20000,
      '2 a ' * 20000,
      '1 g + ' * 20000,
      'a, ' * 20000,
      'harina ' * 20000,
      '١٢٣ g',
      '\u0000\uFFFF',
      '1..2,,3 g de sal',
    ]) {
      IngredientLineParser.parse(text);
    }
    expect(watch.elapsedMilliseconds, lessThan(2000));
  });
}

Matcher _matches((Matcher, String?, String) want) =>
    predicate<(double?, String?, String)>(
      (got) =>
          want.$1.matches(got.$1, {}) && want.$2 == got.$2 && want.$3 == got.$3,
      '$want',
    );
