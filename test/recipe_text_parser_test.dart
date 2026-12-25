import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/domain/model/catalog/models.dart';

ImportedRecipe _parse(String text) => RecipeTextParser.parse(text)!;

List<(double?, String?, String)> _items(ImportedRecipe recipe) => [
  for (final i in recipe.ingredients) (i.quantity, i.unit, i.name),
];

void main() {
  group('Texto pegado', () {
    test('mensaje de WhatsApp con títulos, emojis y numeración', () {
      final recipe = _parse('''
[12/3/26, 10:04:11] Tía Juana: *Polvorones de naranja* 🍊

*Ingredientes (para 24 galletas):*
• 250 g de harina
• 1 cdta de canela
- Sal al gusto

*Preparación:*
1. Mezclar todo.
2. Hornear 25 minutos a 180 °C.
''');
      expect(recipe.name, 'Polvorones de naranja');
      expect(_items(recipe), [
        (250, 'g', 'Harina'),
        (1 / 3, 'cda', 'Canela'),
        (null, null, 'Sal'),
      ]);
      expect(recipe.expectedYield, 24);
      expect(recipe.unsureYieldText, isNull);
      expect(recipe.unitName, 'unidad');
      expect(
        recipe.preparationNotes,
        '1. Mezclar todo.\n2. Hornear 25 minutos a 180 °C.',
      );
      final stage = recipe.stages.single;
      expect(stage.minutes, 25);
      expect(stage.temperatureNote, '180 °C');
      expect(recipe.title, isNull);
      expect(recipe.shelfLifeDays, isNull);
    });

    test('sin ningún título', () {
      final recipe = _parse('''
Panqué de la abuela
3 huevos
2 tazas de harina
Una pizca de sal
Vainilla

Batir los huevos con el azúcar y agregar la harina.
Llevar al horno por 40 minutos.
''');
      expect(recipe.name, 'Panqué de la abuela');
      expect(
        [for (final i in recipe.ingredients) i.name],
        ['Huevos', 'Harina', 'Sal', 'Vainilla'],
      );
      expect(
        recipe.preparationNotes,
        'Batir los huevos con el azúcar y agregar la harina.\n'
        'Llevar al horno por 40 minutos.',
      );
      expect(recipe.stages.single.minutes, 40);
      expect(recipe.stages.single.temperatureNote, '');
      expect(recipe.expectedYield, isNull);
    });

    test('varias partes, cada una con su título', () {
      final recipe = _parse('''
Tarta
Ingredientes para la masa
200 g de harina
Para el relleno:
100 g de queso
Elaboración
Se mezcla todo.
''');
      expect(_items(recipe), [(200, 'g', 'Harina'), (100, 'g', 'Queso')]);
      expect(recipe.preparationNotes, 'Se mezcla todo.');
    });

    test('ingredientes seguidos en un renglón', () {
      final recipe = _parse(
        'Merengue\n'
        'Ingredientes: 4 claras, 1,5 tazas de azúcar y sal\n'
        'Preparación: batir hasta que quede firme.',
      );
      expect(_items(recipe), [
        (4, 'u', 'Claras'),
        (1.5, 'taza', 'Azúcar'),
        (null, null, 'Sal'),
      ]);
      expect(recipe.preparationNotes, 'batir hasta que quede firme.');
    });

    test('con título de ingredientes pero sin el de la preparación', () {
      final recipe = _parse('''
Ingredientes:
2 lb de harina
1 lb de manteca
Mezcla la harina con la manteca.
Hornea a 350 °F.
''');
      expect(recipe.name, '');
      expect(recipe.ingredients, hasLength(2));
      expect(
        recipe.preparationNotes,
        'Mezcla la harina con la manteca.\nHornea a 350 °F.',
      );
      expect(recipe.stages, isEmpty, reason: 'no dice cuántos minutos');
    });

    test('un ingrediente que parece un verbo no corta la lista', () {
      const items =
          'Alfajores\nIngredientes:\n1 lb de harina\nManjar: 200 g\n'
          'Mezcla de frutos secos: 100 g\n3 huevos';
      const names = ['Harina', 'Manjar', 'Mezcla de frutos secos', 'Huevos'];
      expect([for (final i in _parse(items).ingredients) i.name], names);

      // Con el título de la preparación más abajo, tampoco sin cantidad.
      final full = _parse(
        '${items.replaceFirst(': 200 g', '')}\nPreparación:\nHornear.',
      );
      expect([for (final i in full.ingredients) i.name], names);
      expect(full.preparationNotes, 'Hornear.');
    });

    test('guarda el enlace que venga en el mensaje', () {
      final recipe = _parse('''
Galletas
https://ejemplo.com/galletas?id=1.
100 g de harina
50 g de azúcar
''');
      expect(recipe.name, 'Galletas');
      expect(recipe.sourceUrl, 'https://ejemplo.com/galletas?id=1');
    });

    for (final text in [
      '',
      '   \n\n ',
      'Hola, ¿cómo estás?',
      'Mira esta receta https://ejemplo.com/x',
      'Nos vemos a las 8\nLlevo 2 cosas y hablamos con calma de todo lo demás.',
      '🍞🍞🍞',
    ]) {
      test('«${text.trim()}» no es una receta', () {
        expect(RecipeTextParser.parse(text), isNull);
      });
    }

    test('un texto enorme no traba', () {
      final watch = Stopwatch()..start();
      RecipeTextParser.parse('a' * 200000);
      RecipeTextParser.parse('1 huevo\n' * 50000);
      RecipeTextParser.parse('Ingredientes: ${'1 g de sal, ' * 20000}');
      RecipeTextParser.parse('Pan\n1 huevo\n${'hornear 1 a ' * 20000}');
      expect(watch.elapsedMilliseconds, lessThan(4000));
      expect(
        RecipeTextParser.parse('1 huevo\n' * 5000)!.ingredients.length,
        lessThanOrEqualTo(RecipeTextParser.maxIngredients),
      );
    });
  });

  group('Cuántos salen', () {
    for (final (text, count, unitName, unsure) in [
      ('para 24 galletas', 24, 'unidad', false),
      ('Rinde 20', 20, null, true),
      ('24 unidades', 24, 'unidad', false),
      ('Salen 30 polvorones', 30, 'unidad', false),
      ('12 rebanadas', 12, 'rebanada', false),
      ('4 porciones', 4, null, true),
      ('4 personas', 4, null, true),
      ('Para 6 comensales', 6, null, true),
      ('4', 4, null, true),
      ('12-15 unidades', 12, 'unidad', true),
      ('2 docenas de galletas', 24, 'unidad', false),
      ('Raciones: 8', 8, null, true),
      ('1 bizcocho de 22 cm', 1, null, true),
    ]) {
      test('«$text»', () {
        final result = RecipeYield.parse(text)!;
        expect(result.count, count);
        expect(result.unitName, unitName);
        expect(result.unsureText, unsure ? text : isNull);
      });
    }

    for (final text in [
      '',
      'muchas',
      '0 galletas',
      '99999 galletas',
      'x' * 9,
    ]) {
      test('«$text» no dice cuántos', () {
        expect(RecipeYield.parse(text), isNull);
      });
    }

    test('no confunde medidas de la receta con lo que rinde', () {
      final recipe = _parse(
        'Pan\nPara 1 kg de harina\n10 g de sal\n3 huevos\nReposar 30 min.',
      );
      expect(recipe.expectedYield, isNull);
    });
  });

  group('Horno', () {
    for (final (text, minutes, temperature) in [
      ('Hornear 25 minutos a 180 °C.', 25, '180 °C'),
      ('Hornea a 180º durante 20-25 min', 20, '180 °C'),
      ('Precalentar el horno a 200˚C.\nHornear por 1 hora.', 60, '200 °C'),
      ('Horneamos 1 hora y 15 minutos', 75, ''),
      ('Llevar al horno media hora a 160 grados', 30, '160 °C'),
      ('Hornear a 350 °F unos 12 minutos', 12, '350 °F'),
      ('Poner 35 minutos en el horno', 35, ''),
      ('Precalentar 10 minutos el horno. Hornear 30 minutos.', 30, ''),
    ]) {
      test('«$text»', () {
        final stage = OvenStage.find(text)!;
        expect(stage.minutes, minutes);
        expect(stage.temperatureNote, temperature);
        expect(stage.index, 1);
      });
    }

    for (final text in [
      'Batir 10 minutos.',
      'Sacar del horno y dejar reposar 10 minutos.',
      'Precalentar el horno 10 minutos.',
      'Dejar reposar 10 minutos y llevar al horno hasta que dore.',
      'Hornear 30 minutos a 130 °C. Luego hornear 15 minutos a 200 °C.',
      'Hornear 0 minutos',
      '',
    ]) {
      test('«$text» no está claro', () {
        expect(OvenStage.find(text), isNull);
      });
    }

    test('el tiempo de cocción de la página solo vale si se hornea', () {
      expect(
        OvenStage.find(
          'Hornear hasta dorar a 180 °C',
          cookMinutes: 30,
        )!.minutes,
        30,
      );
      expect(OvenStage.find('Hervir la leche', cookMinutes: 30), isNull);
    });
  });

  group('Enlaces', () {
    for (final (text, url) in [
      ('https://ejemplo.com/a', 'https://ejemplo.com/a'),
      ('  http://ejemplo.com/a ', 'https://ejemplo.com/a'),
      ('www.ejemplo.com/receta?x=1', 'https://www.ejemplo.com/receta?x=1'),
      ('ejemplo.com', 'https://ejemplo.com'),
      ('Mira: https://ejemplo.com/a, está buena', 'https://ejemplo.com/a'),
      ('https://yo:clave@ejemplo.com/a', 'https://ejemplo.com/a'),
      ('HTTPS://Ejemplo.com/A', 'https://ejemplo.com/A'),
    ]) {
      test('«$text»', () => expect('${WebLink.find(text)}', url));
    }
    for (final text in [
      'hola',
      '',
      'ftp://ejemplo.com',
      'javascript:alert(1)',
      'file:///etc/hosts',
      'https://',
      'https://%%%',
      '2.5 tazas',
      'content://media/1',
    ]) {
      test('«$text» no lleva a una página', () {
        expect(WebLink.find(text), isNull);
      });
    }
  });
}
