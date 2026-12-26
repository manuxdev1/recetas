import 'package:recetas/data/model/catalog/html_scanner.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// Receta de Wikilibros leída del texto con que se escribe la página. Casi
/// todas llenan la misma plantilla («Datos de receta»).
class WikiRecipeDto {
  const WikiRecipeDto._({
    required this.title,
    required this.ingredients,
    this.notes,
    this.servings,
  });

  /// Título completo de la página.
  final String title;
  final List<ImportedIngredient> ingredients;
  final String? notes;
  final RecipeYield? servings;

  static final RegExp _template = RegExp(
    r'\{\{\s*artes[ _]culinarias/datos de receta\s*(?=[|}])',
    caseSensitive: false,
  );

  /// Plantillas que solo adornan una palabra: queda lo que se lee.
  static const Set<String> _words = {
    'ing',
    'rec',
    'ute',
    'coc',
    'w',
    'wikt',
    'tradicional',
  };

  static final RegExp _comment = RegExp(r'<!--.*?(?:-->|$)', dotAll: true);
  static final RegExp _reference = RegExp(
    r'<ref\b[^>]*/>|<ref\b[^>]*>.*?</ref>|<gallery\b.*?</gallery>',
    caseSensitive: false,
    dotAll: true,
  );
  static final RegExp _lineBreak = RegExp(
    r'<br\s*/?\s*>',
    caseSensitive: false,
  );
  static final RegExp _tag = RegExp(r'</?[a-zA-Z][^<>]{0,300}>');
  static final RegExp _innerTemplate = RegExp(r'\{\{([^{}]*)\}\}');
  static final RegExp _innerLink = RegExp(r'\[\[([^\[\]]*)\]\]');
  static final RegExp _webLink = RegExp(
    r'\[(?:https?:)?//[^\s\]]*\s*([^\]]*)\]',
  );
  static final RegExp _file = RegExp(
    r'^:?\s*(?:archivo|imagen|file|image|categor[ií]a|category)\s*:',
    caseSensitive: false,
  );
  static final RegExp _quotes = RegExp("'{2,}");
  static final RegExp _bullet = RegExp(r'^\s*([*#:;]+)\s*');

  static final RegExp _heading = RegExp(r'^\s*={2,6}|={2,6}\s*$');

  /// Un paso que se quedó pegado al anterior.
  static final RegExp _gluedStep = RegExp(
    r'(?<=[.\p{L}])[ \t]*#[ \t]*(?=\p{Lu})',
    unicode: true,
  );

  /// Lo que sigue a estos títulos no se compra.
  static final RegExp _tools = RegExp(
    r'^(?:necesari[oa]s?|utensilios?|electrodomesticos?|herramientas?|'
    r'equipo|menaje)\b',
  );
  static final RegExp _tool = RegExp(
    r'^(?:tabla|plato|tenedor|cedazo|colador|papel|bol|bowl|molde|batidora|'
    r'licuadora|rodillo|espatula|sarten|olla|cazo|manga pastelera|film)s?\b',
  );

  /// Explican, no nombran nada que comprar.
  static final RegExp _note = RegExp(r'^(?:notas?\b *:?|para \d)');
  static const int _maxProse = 140;

  /// «Agua cantidad necesaria, unos 450 cc. de agua tibia» se dice dos veces.
  static final RegExp _saidTwice = RegExp(
    r'^(\p{L}+) cantidad necesaria,\s+(?=.*\d.* de \1\b)',
    caseSensitive: false,
    unicode: true,
  );
  static final RegExp _asNeeded = RegExp(
    r'(?<=\S),?\s+cantidad necesaria\b,?|^opcionalmente,\s*',
    caseSensitive: false,
  );
  static final RegExp _sentenceEnd = RegExp(r'\.\s+(?=\p{Lu})', unicode: true);

  /// `null` si la página no es una receta (un índice, un artículo).
  static WikiRecipeDto? fromWikitext(String title, String wikitext) {
    final text = wikitext.replaceAll(_comment, '').replaceAll(_reference, '');
    final start = _template.firstMatch(text);
    if (start == null) return null;
    final fields = _fields(text, start.end);
    final ingredients = [
      for (final line in _ingredientLines(fields['ingredientes'] ?? ''))
        ..._ingredient(line),
    ];
    if (ingredients.isEmpty) return null;
    return WikiRecipeDto._(
      title: title,
      ingredients: ingredients,
      notes: _steps(fields['procedimiento'] ?? ''),
      servings: _servings(_clean(fields['comensales'] ?? '')),
    );
  }

  FoundRecipe toDomain() {
    final name = title.substring(title.lastIndexOf('/') + 1).trim();
    final url = Uri.https(
      'es.wikibooks.org',
      '/wiki/${title.replaceAll(' ', '_')}',
    ).toString();
    return FoundRecipe(
      url: url,
      // El «tiempo» de la página es el de toda la receta: no se pasa como el
      // del horno.
      recipe: RecipeTextParser.build(
        name: name,
        ingredients: ingredients,
        notes: notes,
        yields: [?servings],
        sourceUrl: url,
      ),
    );
  }

  /// Separa los datos por los «|» que no están dentro de otra plantilla ni de
  /// un enlace. Si la plantilla quedó sin cerrar, llega hasta el final.
  static Map<String, String> _fields(String text, int start) {
    final fields = <String, String>{};
    var from = start;
    var depth = 0;
    void close(int end) {
      final field = text.substring(from, end);
      final equals = field.indexOf('=');
      if (equals < 0) return;
      final name = plainText(field.substring(0, equals));
      fields.putIfAbsent(name, () => field.substring(equals + 1));
    }

    for (var i = start; i < text.length; i++) {
      final pair = text.startsWith('{{', i) || text.startsWith('[[', i)
          ? 1
          : text.startsWith('}}', i) || text.startsWith(']]', i)
          ? -1
          : 0;
      if (pair != 0) {
        if (pair < 0 && depth == 0 && text[i] == '}') {
          close(i);
          return fields;
        }
        if (pair > 0 || depth > 0) depth += pair;
        i++;
      } else if (text[i] == '|' &&
          (depth == 0 || _isMainField.matchAsPrefix(text, i) != null)) {
        close(i);
        from = i + 1;
        depth = 0;
      }
    }
    close(text.length);
    return fields;
  }

  /// Un dato de la receta empieza aunque lo de antes quedara sin cerrar.
  static final RegExp _isMainField = RegExp(
    r'\|\s*(?:comensales|tiempo|dificultad|ingredientes|procedimiento)\s*=',
    caseSensitive: false,
  );

  /// Texto como se lee, sin la escritura de la wiki.
  static String _clean(String raw) {
    var text = raw.replaceAll(_lineBreak, '\n');
    // De dentro hacia fuera; pocas vueltas bastan.
    for (var turn = 0; turn < 5 && text.contains('{{'); turn++) {
      text = text.replaceAllMapped(_innerTemplate, (m) => _word(m[1]!));
    }
    for (var turn = 0; turn < 3 && text.contains('[['); turn++) {
      text = text.replaceAllMapped(_innerLink, (m) {
        final link = m[1]!;
        if (_file.hasMatch(link)) return '';
        return link.substring(link.lastIndexOf('|') + 1);
      });
    }
    return HtmlScanner.decode(
      text
          .replaceAllMapped(_webLink, (m) => m[1]!)
          .replaceAll(_tag, '')
          .replaceAll(_quotes, '')
          .replaceAll(RegExp(r'\{\{|\}\}|\[\[|\]\]'), ''),
    );
  }

  static String _word(String template) {
    final parts = [for (final p in template.split('|')) p.trim()];
    final values = [
      for (final p in parts.skip(1))
        if (p.isNotEmpty && !p.contains('=')) p,
    ];
    if (values.isEmpty) return '';
    return switch (parts.first.toLowerCase()) {
      'temperatura' => '${values.first} °C',
      'tiempo' => '${values.first} minutos',
      'ter' => values.first,
      final name when _words.contains(name) => values.last,
      _ => '',
    };
  }

  static Iterable<String> _ingredientLines(String raw) sync* {
    final lines = [
      for (final line in _clean(raw).split('\n'))
        if (line.trim().isNotEmpty)
          (
            mark: _bullet.firstMatch(line)?.group(1) ?? '',
            text: line.replaceFirst(_bullet, '').trim(),
          ),
    ];
    final isList = lines.any((l) => l.mark.isNotEmpty && !l.mark.contains(';'));
    for (final (index, line) in lines.indexed) {
      final plain = plainText(line.text);
      if (_tools.hasMatch(plain)) return;
      // Un título de una parte o una frase entre los puntos de la lista.
      if (isList && (line.mark.isEmpty || line.mark.contains(';'))) continue;
      if (_note.hasMatch(plain) ||
          RecipeTextParser.isIngredientsHeading(line.text)) {
        continue;
      }
      final next = index + 1 < lines.length ? lines[index + 1].mark : '';
      final isParent = next.length > line.mark.length && next.contains('*');
      if (isParent &&
          IngredientLineParser.parse(
            line.text,
          ).every((i) => i.quantity == null)) {
        continue;
      }
      yield line.text;
    }
  }

  static Iterable<ImportedIngredient> _ingredient(String raw) {
    final line = raw
        .replaceFirst(_saidTwice, '')
        .replaceFirst(_asNeeded, '')
        .trim();
    var found = IngredientLineParser.parse(line);
    final end = _sentenceEnd.firstMatch(line)?.start;
    if (end != null) {
      // Lo que hay que comprar va en la primera frase; el resto explica.
      final first = IngredientLineParser.parse(line.substring(0, end));
      if (first.isNotEmpty &&
          (first.any((i) => i.quantity != null) ||
              found.every((i) => i.quantity == null))) {
        found = first;
      }
    }
    return found.where(
      (i) =>
          !_tool.hasMatch(plainText(i.name)) &&
          (i.quantity != null || i.originalText.length <= _maxProse),
    );
  }

  static String? _steps(String raw) {
    final steps = <String>[];
    var number = 0;
    for (final line in _clean(raw).replaceAll(_gluedStep, '\n# ').split('\n')) {
      final mark = _bullet.firstMatch(line)?.group(1) ?? '';
      final text = line
          .replaceFirst(_bullet, '')
          .replaceAll(_heading, '')
          .trim();
      if (text.isEmpty) continue;
      if (steps.isEmpty &&
          text.length <= 30 &&
          RecipeTextParser.isPreparationHeading(text)) {
        continue;
      }
      if (mark.startsWith('#') || mark.startsWith('*')) {
        steps.add('${++number}. $text');
      } else {
        number = 0;
        steps.add(text);
      }
    }
    return steps.isEmpty ? null : steps.join('\n');
  }

  /// Casi siempre es para cuántas personas, no cuántas unidades salen.
  static RecipeYield? _servings(String raw) {
    final text = raw
        .replaceFirst(
          RegExp(r'^\s*cantidad para\s*=', caseSensitive: false),
          '',
        )
        .replaceAll('/', '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final counted = RegExp(r'\d\s*[a-z]{3}').hasMatch(plainText(text));
    return RecipeYield.parse(counted ? text : '$text comensales');
  }
}
