import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';

ImportedRecipe _read(String html) =>
    RecipePageDto.fromHtml(html)!.toDomain(sourceUrl: 'https://ejemplo.com/r');

String _ld(Object? json, {String body = ''}) =>
    '<html><head><script type="application/ld+json">${jsonEncode(json)}'
    '</script></head><body>$body</body></html>';

Map<String, Object?> _recipe([Map<String, Object?> extra = const {}]) => {
  '@context': 'https://schema.org',
  '@type': 'Recipe',
  'name': 'Receta de Polvorones',
  'recipeIngredient': ['250 g de harina', '1 pizca de sal'],
  ...extra,
};

List<(double?, String?, String)> _items(ImportedRecipe recipe) => [
  for (final i in recipe.ingredients) (i.quantity, i.unit, i.name),
];

void main() {
  group('JSON-LD', () {
    test('lee todo lo que dice y deja sin decir el resto', () {
      final recipe = _read(
        _ld(
          _recipe({
            'recipeYield': ['24', '24 galletas'],
            'cookTime': 'PT25M',
            'totalTime': 'PT1H30M',
            'recipeInstructions': [
              {'@type': 'HowToStep', 'text': 'Mezclar la harina &amp; la sal.'},
              {'@type': 'HowToStep', 'text': '<p>Hornear a 180&deg;C.</p>'},
            ],
          }),
        ),
      );
      expect(recipe.name, 'Polvorones');
      expect(recipe.sourceUrl, 'https://ejemplo.com/r');
      expect(_items(recipe), [(250, 'g', 'Harina'), (null, null, 'Sal')]);
      expect(recipe.expectedYield, 24);
      expect(recipe.unsureYieldText, isNull);
      expect(
        recipe.preparationNotes,
        '1. Mezclar la harina & la sal.\n2. Hornear a 180°C.',
      );
      expect(recipe.stages.single.minutes, 25);
      expect(recipe.stages.single.temperatureNote, '180 °C');
      expect(recipe.photoPath, isNull);
      expect(recipe.title, isNull);
      expect(recipe.shelfLifeDays, isNull);
    });

    for (final (name, json) in [
      ('en una lista', [_recipe()]),
      (
        'dentro de @graph',
        {
          '@graph': [
            {'@type': 'WebSite', 'name': 'Sitio'},
            _recipe(),
          ],
        },
      ),
      (
        'con @type en lista',
        _recipe({
          '@type': ['NewsArticle', 'Recipe'],
        }),
      ),
      ('con @type completo', _recipe({'@type': 'http://schema.org/Recipe'})),
      ('como mainEntity', {'@type': 'WebPage', 'mainEntity': _recipe()}),
      (
        'con ingredientes en un solo texto',
        _recipe({'recipeIngredient': '250 g de harina\n1 pizca de sal'}),
      ),
      (
        'con ingredientes separados por comas',
        _recipe({'recipeIngredient': '250 g de harina, 1 pizca de sal'}),
      ),
      (
        'con la clave antigua',
        _recipe({
          'recipeIngredient': null,
          'ingredients': ['250 g de harina', '1 pizca de sal'],
        }),
      ),
      (
        'con objetos',
        _recipe({
          'recipeIngredient': [
            {'name': '250 g de harina'},
            7,
            null,
            {'text': '1 pizca de sal'},
          ],
        }),
      ),
    ]) {
      test(name, () {
        expect(_items(_read(_ld(json))), [
          (250, 'g', 'Harina'),
          (null, null, 'Sal'),
        ]);
      });
    }

    for (final (name, value, notes) in [
      ('texto', 'Mezclar.\nHornear.', 'Mezclar.\nHornear.'),
      (
        'HTML',
        '<ol><li>Mezclar.</li><li>Hornear.</li></ol>',
        'Mezclar.\nHornear.',
      ),
      (
        'lista de textos',
        ['Mezclar.', '2. Hornear.'],
        '1. Mezclar.\n2. Hornear.',
      ),
      (
        'secciones',
        [
          {
            '@type': 'HowToSection',
            'name': 'Masa',
            'itemListElement': [
              {'@type': 'HowToStep', 'text': 'Mezclar.'},
              {'@type': 'HowToStep', 'name': 'Reposar.'},
            ],
          },
          {
            '@type': 'HowToSection',
            'name': 'Horno',
            'itemListElement': {'@type': 'HowToStep', 'text': 'Hornear.'},
          },
        ],
        'Masa:\n1. Mezclar.\n2. Reposar.\n\nHorno:\nHornear.',
      ),
      ('nada', 12, null),
    ]) {
      test('preparación como $name', () {
        final recipe = _read(_ld(_recipe({'recipeInstructions': value})));
        expect(recipe.preparationNotes, notes);
      });
    }

    for (final (value, count, unsure) in [
      (4, 4, '4'),
      ('4 porciones', 4, '4 porciones'),
      (['4', '4 porciones'], 4, '4 porciones'),
      ({'@type': 'QuantitativeValue', 'value': 20}, 20, '20'),
      ('30 galletas', 30, null),
      (null, null, null),
      ('varias', null, null),
    ]) {
      test('cuántos salen: $value', () {
        final recipe = _read(_ld(_recipe({'recipeYield': value})));
        expect(recipe.expectedYield, count);
        expect(recipe.unsureYieldText, unsure);
      });
    }

    test('el tiempo total no es tiempo de horno', () {
      final recipe = _read(
        _ld(
          _recipe({
            'totalTime': 'PT2H',
            'recipeInstructions': 'Hornear hasta dorar.',
          }),
        ),
      );
      expect(recipe.stages, isEmpty);
    });

    test('saltos crudos, comas de más, comentario y un bloque roto', () {
      final recipe = _read('''
<script type="application/ld+json">{roto</script>
<SCRIPT TYPE='application/ld+json; charset=utf-8'><!--
{"@type":"Recipe","name":"Pan
de casa","recipeIngredient":["250 g de harina","1 huevo",],}
--></SCRIPT>''');
      expect(recipe.name, 'Pan de casa');
      expect(recipe.ingredients, hasLength(2));
    });

    test('sin ingredientes en los datos, los busca en la página', () {
      final recipe = _read(
        _ld(
          _recipe({
            'recipeIngredient': [],
            'recipeInstructions': 'Mezclar todo.',
          }),
          body: '''
<nav><ul><li>Ingredientes</li><li>Inicio</li></ul></nav>
<h1>Polvorones caseros</h1>
<p><strong>Ingredientes para 12-15 unidades</strong></p>
<ul><li>350 g de harina</li><li>2 huevos</li><li>Un chorrito de anís</li></ul>
<h2>Consejos</h2><ul><li>3 trucos</li></ul>''',
        ),
      );
      expect(recipe.name, 'Polvorones');
      expect(_items(recipe), [
        (350, 'g', 'Harina'),
        (2, 'u', 'Huevos'),
        (null, null, 'Anís'),
      ]);
      expect(recipe.expectedYield, 12);
      expect(recipe.unsureYieldText, isNotNull);
      expect(recipe.preparationNotes, 'Mezclar todo.');
    });
  });

  test('microdatos', () {
    final recipe = _read('''
<div itemscope itemtype="http://schema.org/Recipe">
<h1 itemprop="name">Pan&eacute; dulce</h1>
<span itemprop="recipeYield">20 unidades</span>
<time itemprop="cookTime" datetime="PT40M">40 min</time>
<ul><li itemprop="recipeIngredient"><span>250</span> <span>g</span> harina</li>
<li itemprop="ingredients">2 huevos<br></li></ul>
<div itemprop="recipeInstructions"><p>Mezclar.</p><div>Hornear a 170 &ordm;C.</div></div>
</div>''');
    expect(recipe.name, 'Pané dulce');
    expect(_items(recipe), [(250, 'g', 'Harina'), (2, 'u', 'Huevos')]);
    expect(recipe.expectedYield, 20);
    expect(recipe.preparationNotes, 'Mezclar.\nHornear a 170 ºC.');
    expect(recipe.stages.single.minutes, 40);
  });

  group('HTML a la vista', () {
    test('títulos, listas y partes', () {
      final recipe = _read('''
<html><head><title>Tarta de queso | Mi sitio</title><style>li{}</style></head>
<body><h1>Mi sitio</h1><h1>Tarta de queso</h1>
<h2>Ingredientes</h2><h3>Para la base</h3>
<ul><li><p>200 g de galletas</p></li><li>½ taza de mantequilla</li></ul>
<h3>Para el relleno:</h3><ul><li>3 huevos<li>Vainilla</ul>
<h2>Elaboraci&oacute;n</h2>
<h3>Paso 1</h3><p>Triturar las galletas.</p>
<p>Hornear 50 minutos a 160 &deg;C.</p>
<h2>Comentarios</h2><p>¡Qué rica!</p></body></html>''');
      expect(recipe.name, 'Tarta de queso');
      expect(
        [for (final i in recipe.ingredients) i.name],
        ['Galletas', 'Mantequilla', 'Huevos', 'Vainilla'],
      );
      expect(recipe.preparationNotes, contains('Triturar las galletas.'));
      expect(recipe.preparationNotes, isNot(contains('rica')));
      expect(recipe.stages.single.minutes, 50);
    });

    test('renglones con <br> en vez de lista', () {
      final recipe = _read(
        '<h1>Pan</h1><p><b>Ingredientes:</b><br>500 g de harina<br/>10 g de '
        'sal</p><p><b>Preparación:</b></p><p>Amasar bien.</p>',
      );
      expect(recipe.ingredients, hasLength(2));
      expect(recipe.preparationNotes, 'Amasar bien.');
    });

    test('salta un título sin pasos y para antes de lo que no es receta', () {
      final recipe = _read('''
<h1>Pan</h1><h2>Ingredientes</h2><ul><li>1 lb de harina</li><li>2 huevos</li>
</ul><h2>Cómo hacer pan</h2><p>24 de diciembre - 12:55 Hrs</p>
<h2>Preparación</h2><p>1 Amasar bien.</p><p>Editar receta</p><p>Ver más</p>''');
      expect(recipe.preparationNotes, '1 Amasar bien.');
    });

    for (final (name, html) in [
      ('vacía', ''),
      ('sin receta', '<h1>Noticias</h1><p>Hoy llovió 3 horas.</p>'),
      (
        'con lista sin cantidades',
        '<h2>Ingredientes</h2><ul><li>Inicio</li><li>Contacto</li>'
            '<li>Blog</li></ul>',
      ),
      ('que no es HTML', '%PDF-1.4 \u0000\u0001'),
      ('con Recipe vacío', _ld({'@type': 'Recipe'})),
    ]) {
      test('página $name', () => expect(RecipePageDto.fromHtml(html), isNull));
    }
  });

  test('HTML malformado o malicioso no traba ni falla', () {
    const n = 200000;
    final watch = Stopwatch()..start();
    for (final html in [
      '<' * n,
      '<a ' * n,
      '<!--' * n,
      '<li>' * n,
      '<div>' * n,
      '</div>' * n,
      '<nav>' * n,
      '&' * n,
      '&#99999999;&#xD800;&#0;' * 10000,
      '<h2>Ingredientes</h2>' * 20000,
      '<h2>Ingredientes</h2><p>hola</p>' * 20000,
      '<p>Preparación</p>' * 20000,
      '<div itemtype="schema.org/Recipe">${'<p itemprop="recipeIngredient">1 g de sal' * 20000}',
      '<script type="application/ld+json">' * 20000,
      '<script type="application/ld+json">${'[' * n}</script>',
      '<script type="application/ld+json">${'{"a":' * 50000}1${'}' * 50000}</script>',
      '<p class="abc',
      '<p class=${'"' * n}',
      _ld(_recipe({'recipeIngredient': List.filled(50000, '1 g de sal')})),
      _ld(_recipe({'name': 'x' * n, 'recipeInstructions': 'hornear ' * n})),
      '<h1>${'a ' * n}</h1><h2>Ingredientes</h2>${'<li>1 huevo</li>' * 20000}',
    ]) {
      RecipePageDto.fromHtml(html)?.toDomain(sourceUrl: '');
    }
    expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
  });
}
