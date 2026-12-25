import 'dart:convert';

import 'package:recetas/data/model/catalog/html_scanner.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// Receta encontrada en una página web. Primero mira los datos que las páginas
/// ponen para los buscadores (schema.org) y, si no están, lo que se ve.
class RecipePageDto {
  const RecipePageDto._({
    required this.name,
    required this.ingredientLines,
    this.notes,
    this.yields = const [],
    this.cookMinutes,
  });

  final String name;
  final List<String> ingredientLines;
  final String? notes;
  final List<RecipeYield> yields;
  final int? cookMinutes;

  static const int _maxJsonNodes = 20000;
  static const int _maxDepth = 12;
  static const int _maxSteps = 200;
  static const int _maxCandidates = 40;

  /// `null` si en la página no hay una receta que se pueda leer.
  static RecipePageDto? fromHtml(String html) {
    final page = HtmlScanner(html);
    final recipes = [for (final raw in page.jsonLd) ..._findRecipes(raw)];
    final data =
        recipes.where((r) => _ingredientsOf(r).isNotEmpty).firstOrNull ??
        // Varias sin ingredientes son sugerencias de otras recetas.
        (recipes.length == 1 ? recipes.single : null);

    var ingredients = data == null ? const <String>[] : _ingredientsOf(data);
    final dataName = data == null ? '' : _text(data['name']);
    final fromData = ingredients.isNotEmpty;
    var notes = data == null ? null : _instructions(data['recipeInstructions']);
    var cookMinutes = data == null ? null : _minutes(data['cookTime']);
    final yields = data == null
        ? <RecipeYield>[]
        : _yields(data['recipeYield'] ?? data['yield']);

    List<String> props(String name) => [
      for (final prop in page.props)
        if (prop.name == name && prop.value.isNotEmpty) prop.value,
    ];
    if (ingredients.isEmpty) {
      ingredients = [...props('recipeingredient'), ...props('ingredients')];
    }
    notes = _blankToNull(notes) ?? props('recipeinstructions').join('\n');
    cookMinutes ??= _minutes(props('cooktime').firstOrNull);
    if (yields.isEmpty) yields.addAll(_yields(props('recipeyield')));

    var after = 0;
    if (_parsed(ingredients).isEmpty) {
      final visible = _visibleIngredients(page.blocks);
      if (visible == null) return null;
      ingredients = visible.lines;
      after = visible.end;
      final said = RecipeTextParser.yieldIn(visible.heading);
      if (yields.isEmpty && said != null) yields.add(said);
    }
    notes = _blankToNull(notes) ?? _visiblePreparation(page.blocks, after);

    return RecipePageDto._(
      name: RecipeTextParser.cleanTitle(
        fromData && dataName.isNotEmpty ? dataName : _pageName(page, dataName),
      ),
      ingredientLines: ingredients,
      notes: notes,
      yields: yields,
      cookMinutes: cookMinutes,
    );
  }

  ImportedRecipe toDomain({required String sourceUrl}) =>
      RecipeTextParser.build(
        name: name,
        ingredients: _parsed(ingredientLines),
        notes: notes,
        yields: yields,
        cookMinutes: cookMinutes,
        sourceUrl: sourceUrl,
      );

  static List<ImportedIngredient> _parsed(List<String> lines) => [
    for (final line in lines.take(RecipeTextParser.maxIngredients))
      ...IngredientLineParser.parse(line),
  ];

  static String? _blankToNull(String? text) =>
      text == null || text.trim().isEmpty ? null : text;

  static String _pageName(HtmlScanner page, String dataName) {
    final headings = [
      for (final block in page.blocks)
        if (block.level == 1) block.text,
    ];
    // El nombre del sitio también puede ser un título: vale el que repite la
    // pestaña.
    return headings.where((h) => page.title.startsWith(h)).firstOrNull ??
        (dataName.isNotEmpty ? dataName : null) ??
        headings.firstOrNull ??
        page.title.split(RegExp(r'\s[|–—-]\s')).first;
  }

  // --- Datos para buscadores (JSON-LD) ---

  static List<Map<String, Object?>> _findRecipes(String raw) {
    final json = _decodeJson(raw);
    final found = <Map<String, Object?>>[];
    final pending = <(Object?, int)>[(json, 0)];
    // Con tope: los datos vienen de cualquier página.
    for (var i = 0; i < pending.length && i < _maxJsonNodes; i++) {
      final (node, depth) = pending[i];
      if (node is Map<String, Object?> && _isRecipe(node['@type'])) {
        found.add(node);
        continue;
      }
      if (depth >= _maxDepth) continue;
      final children = switch (node) {
        final Map<String, Object?> map => map.values,
        final List<Object?> list => list,
        _ => const <Object?>[],
      };
      for (final child in children.take(_maxJsonNodes)) {
        if (child is Map || child is List) pending.add((child, depth + 1));
      }
    }
    return found;
  }

  static bool _isRecipe(Object? type) => switch (type) {
    final String name => name == 'Recipe' || name.endsWith('/Recipe'),
    final List<Object?> names => names.any((n) => n is String && _isRecipe(n)),
    _ => false,
  };

  static Object? _decodeJson(String raw) {
    // Muchas páginas dejan saltos de línea crudos dentro de los textos.
    final text = raw
        .replaceAll(RegExp('[\u0000-\u001f]'), ' ')
        .replaceAll(
          RegExp(r'<!--|-->|(?://\s?)?<!\[CDATA\[|(?://\s?)?\]\]>'),
          '',
        )
        .trim()
        .replaceFirst(RegExp(r';$'), '');
    for (final attempt in [
      () => text,
      () => text.replaceAllMapped(RegExp(r',\s*([}\]])'), (m) => m[1]!),
      () => HtmlScanner.decode(text),
    ]) {
      try {
        return jsonDecode(attempt());
      } catch (_) {}
    }
    return null;
  }

  static List<String> _ingredientsOf(Map<String, Object?> recipe) {
    final value = recipe['recipeIngredient'] ?? recipe['ingredients'];
    if (value is String) {
      final lines = _text(value).split('\n');
      return lines.length > 1
          ? lines
          : [
              for (final i in RecipeTextParser.inlineList(lines.single))
                i.originalText,
            ];
    }
    if (value is! List) return const [];
    return [
      for (final item in value.take(RecipeTextParser.maxIngredients))
        if (_text(item) case final text when text.isNotEmpty)
          text.replaceAll('\n', ' '),
    ];
  }

  static List<RecipeYield> _yields(Object? value) {
    final texts = [
      for (final item in value is List ? value.take(5) : [value])
        switch (item) {
          final num n => '${n.toInt()}',
          {'value': final Object v} => _text('$v'),
          _ => _text(item),
        },
    ];
    // «4 porciones» dice más que «4».
    texts.sort((a, b) => b.length.compareTo(a.length));
    return [for (final text in texts) ?RecipeYield.parse(text)];
  }

  /// Texto sin etiquetas ni entidades; de un objeto, su `text` o su `name`.
  static String _text(Object? value) {
    if (value is Map) return _text(value['text'] ?? value['name']);
    if (value is! String) return '';
    // Hay páginas que codifican las entidades dos veces.
    // JSON admite medio emoji suelto («\ud83c»), que no se puede pintar.
    final text = HtmlScanner.decode(
      value,
    ).replaceAll(RegExp('[\\ud800-\\udfff]', unicode: true), '');
    if (!text.contains('<')) return HtmlScanner.decode(text).trim();
    return HtmlScanner(text).blocks.map((b) => b.text).join('\n');
  }

  static String? _instructions(Object? value) {
    final lines = <String>[];
    void add(Object? node, int depth) {
      if (depth > _maxDepth || lines.length > _maxSteps) return;
      if (node is String) {
        lines.add(_text(node));
      } else if (node is List) {
        final steps = <String>[];
        void close() {
          lines.addAll(_numbered(steps));
          steps.clear();
        }

        for (final item in node.take(_maxSteps)) {
          if (item is Map && item['itemListElement'] != null) {
            close();
            add(item, depth + 1);
          } else {
            final text = _text(item);
            if (text.isNotEmpty) steps.add(text);
          }
        }
        close();
      } else if (node is Map) {
        final parts = node['itemListElement'];
        if (parts == null) {
          lines.add(_text(node));
          return;
        }
        final name = _text(node['name']);
        if (name.isNotEmpty) {
          if (lines.isNotEmpty) lines.add('');
          lines.add(name.endsWith(':') ? name : '$name:');
        }
        add(parts is List ? parts : [parts], depth + 1);
      }
    }

    add(value, 0);
    return _blankToNull(lines.join('\n'));
  }

  static List<String> _numbered(List<String> steps) =>
      steps.length < 2 || steps.any((s) => s.contains('\n'))
      ? List.of(steps)
      : [
          for (final (index, step) in steps.indexed)
            RegExp(r'^\d').hasMatch(step) ? step : '${index + 1}. $step',
        ];

  /// Minutos de una duración ISO 8601 («PT1H15M»).
  static int? _minutes(Object? value) {
    if (value is! String) return null;
    final match = RegExp(
      r'^P(?:\d{1,3}D)?T(?:(\d{1,3})H)?(?:(\d{1,4})M)?',
    ).firstMatch(value.trim());
    if (match == null) return null;
    final total = int.parse(match[1] ?? '0') * 60 + int.parse(match[2] ?? '0');
    return total > 0 ? total : null;
  }

  // --- Lo que se ve en la página ---

  /// La lista que sigue a un título «Ingredientes».
  static ({List<String> lines, String heading, int end})? _visibleIngredients(
    List<HtmlBlock> blocks,
  ) {
    var candidates = 0;
    for (final (index, block) in blocks.indexed) {
      if (block.isItem || !RecipeTextParser.isIngredientsHeading(block.text)) {
        continue;
      }
      if (++candidates > _maxCandidates) return null;
      final items = <String>[];
      final plain = <String>[];
      var others = 0;
      var end = index + 1;
      for (
        ;
        end < blocks.length && items.length < RecipeTextParser.maxIngredients;
        end++
      ) {
        final next = blocks[end];
        if (next.isItem) {
          items.add(next.text);
          others = 0;
          continue;
        }
        if (RecipeTextParser.isPreparationHeading(next.text)) break;
        // «Para el relleno» abre otra parte de la misma lista.
        final isPart =
            next.text.length <= 80 &&
            (IngredientLineParser.parse(next.text).isEmpty ||
                RecipeTextParser.isIngredientsHeading(next.text));
        if (isPart) continue;
        if (next.level > 0 && (items.isNotEmpty || plain.isNotEmpty)) break;
        if (++others > (items.isEmpty ? 40 : 3)) break;
        if (items.isEmpty && next.level == 0 && next.text.length <= 150) {
          plain.add(next.text);
        }
      }
      for (final lines in [items, plain]) {
        final parsed = _parsed(lines);
        final measured = parsed.where((i) => i.quantity != null).length;
        if (measured >= 2 && measured * 3 >= parsed.length) {
          return (lines: lines, heading: block.text, end: end);
        }
      }
    }
    return null;
  }

  static final RegExp _notPreparation = RegExp(
    r'^(?:comentarios?|deja (?:un|tu) comentario|consejos|trucos|notas|'
    r'informacion nutricional|valores? nutricional|compart|'
    r'(?:otras )?recetas (?:relacionadas|similares|parecidas)|'
    r'te puede interesar|tambien te|editar receta|ver informe|otros temas|'
    r'mas (?:recetas|informacion)|etiquetas|archivado en|publicidad|'
    r'siguenos|suscrib|newsletter|prohibid|relacionados|publicado|'
    r'actualizado|te recomendamos|seguir leyendo|puedes leer)',
  );

  static String? _visiblePreparation(List<HtmlBlock> blocks, int from) {
    for (var i = from; i < blocks.length; i++) {
      final heading = blocks[i];
      if (heading.isItem ||
          !RecipeTextParser.isPreparationHeading(heading.text)) {
        continue;
      }
      final steps = <HtmlBlock>[];
      var length = 0;
      for (final next in blocks.skip(i + 1)) {
        final closes = heading.level == 0
            ? next.level > 0
            : next.level > 0 && next.level <= heading.level;
        if (closes ||
            length > PreparationNotes.maxLength ||
            (next.text.length <= 80 &&
                _notPreparation.hasMatch(plainText(next.text)))) {
          break;
        }
        steps.add(next);
        length += next.text.length;
      }
      // Un título suelto (un enlace del índice, la fecha) no trae los pasos.
      if (!steps.any((s) => RecipeTextParser.isStep(s.text))) continue;
      final texts = [for (final step in steps) step.text];
      return (steps.every((s) => s.isItem) ? _numbered(texts) : texts).join(
        '\n',
      );
    }
    return null;
  }
}
