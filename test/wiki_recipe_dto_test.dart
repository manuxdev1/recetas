// Textos inventados con la forma de las páginas reales de Wikilibros.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';

const String _root = 'Artes culinarias/Recetas/';

FoundRecipe? _read(String text, {String title = 'Pan de prueba'}) =>
    WikiRecipeDto.fromWikitext('$_root$title', text)?.toDomain();

String _template({
  String servings = '8',
  required String ingredients,
  String steps = '# Mezclar todo.',
}) =>
    '{{Artes culinarias/Datos de receta\n|comensales = $servings\n'
    '|tiempo = 90 minutos\n|dificultad = 2\n|ingredientes = $ingredients\n'
    '|procedimiento = $steps\n}}\n[[Categoría:Recetas]]';

String _line(ImportedIngredient i) => '${i.name}|${i.quantity}|${i.unit}';

List<String> _lines(FoundRecipe? found) => [
  for (final i in found!.recipe.ingredients) _line(i),
];

void main() {
  test('plantilla en renglones, con enlaces y plurales pegados', () {
    final found = _read(
      _template(
        ingredients:
            '\n* 250 g de {{ing|harina}} de [[w:trigo|trigo]]\n'
            '* 3 {{ing|huevo}}s\n* 2 cucharadas de {{ing|azúcar|azúcar}}',
        steps:
            '\n# Batir con la {{ute|batidora|batidora}}.\n'
            '# Hornear a {{temperatura|170}} durante {{tiempo|45}}.',
      ),
      title: 'Panqué de prueba',
    );
    expect(found!.name, 'Panqué de prueba');
    expect(_lines(found), [
      'Harina de trigo|250.0|g',
      'Huevos|3.0|u',
      'Azúcar|2.0|cda',
    ]);
    expect(
      found.recipe.preparationNotes,
      '1. Batir con la batidora.\n2. Hornear a 170 °C durante 45 minutos.',
    );
    expect(found.recipe.stages.single.minutes, 45);
    expect(found.recipe.stages.single.temperatureNote, '170 °C');
    expect(found.isReadable, isTrue);
    expect(
      found.url,
      'https://es.wikibooks.org/wiki/Artes_culinarias/Recetas/'
      'Panqu%C3%A9_de_prueba',
    );
    expect(found.recipe.sourceUrl, found.url);
  });

  test('todo seguido, con utensilios y notas al pie que no se compran', () {
    final found = _read(
      '{{Artes culinarias/Datos de receta|comensales = 8|tiempo = 90|'
      'dificultad = 2|ingredientes = * {{ing|harina|Harina}} de trigo 500 g.\n'
      '* {{ing|sal|Sal}} 10 g<ref>[http://ejemplo.com/x Una | página]</ref> '
      '({{ing|opcional}} en el pan sin sal).\n'
      "\n'''Necesario'''\n* Un bol\n* 1 cuchara de madera|procedimiento =\n"
      '# Amasar.}}',
    );
    expect(_lines(found), ['Harina de trigo|500.0|g', 'Sal|10.0|g']);
    expect(found!.recipe.preparationNotes, '1. Amasar.');
  });

  test('las notas y los comentarios no son ingredientes', () {
    final found = _read(
      '<!--\nEjemplo: {{Artes culinarias/Datos de receta|ingredientes = '
      '* 9 kg de nada|procedimiento = x}}\n-->\n'
      '${_template(servings: '4 <!-- o "cantidad para = XX unidades" -->', ingredients: "<!-- cambia esto -->\n* '''Nota''': el pan es de 450 g.\n* 2 tazas de harina\n* 1 taza de agua")}',
    );
    expect(_lines(found), ['Harina|2.0|taza', 'Agua|1.0|taza']);
    expect(found!.recipe.expectedYield, 4);
    expect(found.recipe.unsureYieldText, '4 comensales');
  });

  test('partes con títulos en negrita o de lista y pasos por partes', () {
    final found = _read(
      _template(
        ingredients:
            "\n;Masa:\n* 200 g de harina\n'''Relleno''':\n* 100 g de queso\n"
            'Se mide con un vaso.\n',
        steps:
            '\n;Para la masa:\n# Amasar.# Reposar.\n== Relleno ==\n# Rallar.',
      ),
    );
    expect(_lines(found), ['Harina|200.0|g', 'Queso|100.0|g']);
    expect(
      found!.recipe.preparationNotes,
      'Para la masa:\n1. Amasar.\n2. Reposar.\nRelleno\n1. Rallar.',
    );
  });

  test('lista dentro de otra: el de arriba es un título', () {
    final found = _read(
      _template(
        ingredients:
            '\n* Bizcocho\n** 6 huevos\n** Azúcar (170g)\n* 2 vasos de agua '
            '(500 g)\n* Glaseado:\n** 90 g de azúcar glas',
      ),
    );
    expect(_lines(found), [
      'Huevos|6.0|u',
      'Azúcar|170.0|g',
      // No se sabe si son los dos vasos o cada uno: se pregunta.
      'Agua|2.0|null',
      'Azúcar glas|90.0|g',
    ]);
  });

  test('ingredientes con «:» o con número en vez de viñeta', () {
    expect(
      _lines(
        _read(_template(ingredients: '\n:1 L de leche\n:200 g de azúcar')),
      ),
      ['Leche|1.0|L', 'Azúcar|200.0|g'],
    );
    expect(
      _lines(
        _read(_template(ingredients: '\n#8 cucharadas de manteca\n#1 huevo')),
      ),
      ['Manteca|8.0|cda', 'Huevo|1.0|u'],
    );
  });

  test('todos los ingredientes en un renglón partido con <br/>', () {
    final found = _read(
      _template(
        ingredients: ' 6 huevos<br/>12 cucharadas de azúcar<br />2 limones',
        steps: ' Elaboración.\nMezclar y freír.',
      ),
    );
    expect(_lines(found), ['Huevos|6.0|u', 'Azúcar|12.0|cda', 'Limones|2.0|u']);
    expect(found!.recipe.preparationNotes, 'Mezclar y freír.');
  });

  test('con dos recetas en la página vale la primera', () {
    final one = _template(ingredients: '\n* 1 kg de harina\n* 1 huevo');
    final two = _template(ingredients: '\n* 7 kg de harina\n* 9 huevos');
    expect(_lines(_read('== Primera ==\n$one\n== Segunda ==\n$two')), [
      'Harina|1.0|kg',
      'Huevo|1.0|u',
    ]);
  });

  test('la foto y la caja de datos de delante no estorban', () {
    final found = _read(
      '[[Archivo:Foto.jpg|thumb|Un [[pan]] rico]]\n'
      '{{Artes culinarias/Información receta|\nEl pan es {{w|pan}}.}}\n'
      '${_template(ingredients: '\n* 1 kg de harina\n* [[Archivo:H.jpg|20px]] 2 huevos')}',
    );
    expect(_lines(found), ['Harina|1.0|kg', 'Huevos|2.0|u']);
  });

  test('las explicaciones largas no tapan la cantidad', () {
    final found = _read(
      _template(
        ingredients:
            '\n* {{ing|Agua}} cantidad necesaria, unos 450 cc. de agua tibia '
            '(no más de 40ºC).\n'
            '* {{ing|Aceite}} 1 cucharada. Es opcional: hará que el pan dure '
            'menos.\n'
            '* {{ing|Levadura}} seca, 40 g. Al estar seca es fácil de usar, y '
            'se echa con la harina.\n'
            '* 500 g. Harina\n'
            '* Opcionalmente, pasas.\n'
            '* Para 6 claras (190 g), hacen falta 280 g de azúcar.',
      ),
    );
    expect(_lines(found), [
      'Agua tibia|450.0|ml',
      'Aceite|1.0|cda',
      'Levadura seca|40.0|g',
      'Harina|500.0|g',
      'Pasas|null|null',
    ]);
  });

  test('platos y tablas entre los ingredientes no se compran', () {
    final found = _read(
      _template(
        ingredients:
            '\n* Papel encerado\n* 1 tabla\n* 1 plato hondo\n* 1 huevo\n'
            '* 2 tazas de azúcar\n* 1 plátano',
      ),
    );
    expect(_lines(found), ['Huevo|1.0|u', 'Azúcar|2.0|taza', 'Plátano|1.0|u']);
  });

  test('una plantilla sin cerrar llega hasta el final', () {
    final found = _read(
      '{{Artes culinarias/Datos de receta|ingredientes =\n* 1 kg de harina\n'
      '* 2 huevos {{ing|frescos\n|procedimiento =\n# Mezclar.',
    );
    expect(found, isNotNull);
    expect(_lines(found).first, 'Harina|1.0|kg');
  });

  test('el tiempo total no es tiempo de horno', () {
    final found = _read(
      _template(
        ingredients: '\n* 1 kg de harina\n* 2 huevos',
        steps: '\n# Meter al horno hasta que dore.',
      ),
    );
    expect(found!.recipe.stages, isEmpty);
  });

  group('cuántos salen', () {
    ImportedRecipe yields(String servings) => _read(
      _template(
        servings: servings,
        ingredients: '\n* 1 kg de harina\n* 1 huevo',
      ),
    )!.recipe;

    for (final (text, count, unsure) in [
      ('6', 6, '6 comensales'),
      ('8/10', 8, '8-10 comensales'),
      ('8 personas', 8, '8 personas'),
      ('más de 8', 8, 'más de 8 comensales'),
      ('cantidad para = 24 unidades', 24, null),
      ('Nº de comensales', null, null),
      ('Sin determinar', null, null),
      ('', null, null),
    ]) {
      test('«$text»', () {
        final recipe = yields(text);
        expect(recipe.expectedYield, count);
        expect(recipe.unsureYieldText, unsure);
      });
    }
  });

  test('sin cantidades se encuentra, pero no se puede leer bien', () {
    final found = _read(
      _template(ingredients: '\n* {{ing|Harina}}\n* {{ing|Huevo}}\n* Azúcar'),
      title: 'Galleta sin medidas',
    );
    expect(found!.isReadable, isFalse);
    // Lo leído sirve para completarlo a mano, con su enlace.
    final again = RecipeTextParser.parse(found.asText)!;
    expect(again.name, 'Galleta sin medidas');
    expect(
      [for (final i in again.ingredients) i.name],
      ['Harina', 'Huevo', 'Azúcar'],
    );
    expect(again.preparationNotes, contains('Mezclar todo.'));
    expect(again.sourceUrl, found.url);
    expect(again.expectedYield, 8);
  });

  test('un renglón con dos ingredientes no se repite al completarlo', () {
    final found = _read(
      _template(ingredients: '\n* Harina\n* Sal y azúcar\n* Pimiento rojo'),
    )!;
    expect(found.recipe.ingredients, hasLength(4));
    final again = RecipeTextParser.parse(found.asText)!;
    expect(again.ingredients, hasLength(4));
  });

  test('índices y páginas sin ingredientes no salen', () {
    expect(_read('{{abc_glosario}}\n* {{rec|Pan}}\n* {{rec|Flan}}'), isNull);
    expect(_read(_template(ingredients: '\n')), isNull);
  });

  group('respuesta de la búsqueda', () {
    Map<String, Object?> page(int index, String title, String text) => {
      'title': '$_root$title',
      'index': index,
      'revisions': [
        {
          'slots': {
            'main': {'content': text},
          },
        },
      ],
    };
    final good = _template(ingredients: '\n* 1 kg de harina\n* 1 huevo');

    test('sigue el orden del buscador y da por dónde seguir', () {
      final result = RecipeSearchDto.fromBody(
        jsonEncode({
          'continue': {'gsroffset': 10, 'continue': 'gsroffset||'},
          'query': {
            'pages': [
              page(2, 'Flan', good),
              page(3, 'F', '{{abc_glosario}}'),
              page(1, 'Pan', good),
              {'title': 7, 'index': 'x'},
              'basura',
            ],
          },
        }),
      ).toDomain();
      expect([for (final r in result.recipes) r.name], ['Pan', 'Flan']);
      expect(result.nextOffset, 10);
    });

    test('sin resultados', () {
      final result = RecipeSearchDto.fromBody(
        '{"batchcomplete":true}',
      ).toDomain();
      expect(result.recipes, isEmpty);
      expect(result.nextOffset, isNull);
    });

    for (final (body, error) in [
      (
        '{"error":{"code":"cirrussearch-too-busy-error"}}',
        RecipeSourceError.busy,
      ),
      ('{"error":{"code":"ratelimited"}}', RecipeSourceError.busy),
      ('{"error":{"code":"badvalue"}}', RecipeSourceError.siteFailed),
      ('<html>', RecipeSourceError.siteFailed),
      ('[]', RecipeSourceError.siteFailed),
      ('{"query":{"pages":"x"}}', RecipeSourceError.siteFailed),
    ]) {
      test('error: $body', () {
        expect(
          () => RecipeSearchDto.fromBody(body),
          throwsA(
            isA<RecipeSourceException>().having((e) => e.error, 'error', error),
          ),
        );
      });
    }
  });
}
