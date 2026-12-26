import 'package:recetas/domain/model/catalog/imported_recipe.dart';
import 'package:recetas/domain/model/catalog/ingredient_line_parser.dart';
import 'package:recetas/domain/model/catalog/oven_stage.dart';
import 'package:recetas/domain/model/catalog/preparation_notes.dart';
import 'package:recetas/domain/model/catalog/recipe_yield.dart';
import 'package:recetas/domain/model/catalog/supply_matcher.dart';
import 'package:recetas/domain/model/catalog/web_link.dart';

enum _Section { intro, ingredients, preparation }

/// Arma una receta con un texto pegado (WhatsApp, notas, una página).
abstract final class RecipeTextParser {
  static const int maxLength = 60000;

  /// Las mismas que admite el archivo de una receta compartida.
  static const int maxIngredients = 200;
  static const int _maxTitle = 120;
  static const int _maxHeading = 80;

  /// «[12/3/26, 10:04] Juana: » de un mensaje copiado con su fecha.
  static final RegExp _chatStamp = RegExp(
    r'^\s*\[\d{1,2}[/.]\d{1,2}[/.]\d{2,4},[^\]]{1,24}\]\s*(?:[^:]{1,40}:)?',
  );
  static final RegExp _ingredientsHeading = RegExp(
    r'^(?:lista de |los )?ingredientes\b|'
    r'^(?:que )?(?:necesitas|necesitamos|necesitaras|vas a necesitar)\b|'
    r'^lo que (?:necesitas|lleva)\b',
  );
  static final RegExp _preparationHeading = RegExp(
    r'^(?:(?:modo|forma) de )?(?:preparacion|elaboracion)\b|'
    r'^instrucciones\b|^procedimiento\b|^pasos\b|^paso a paso\b|^metodo\b|'
    r'^modo de hacer|^como (?:se )?(?:hac|prepar|elabor)',
  );
  static final RegExp _details = RegExp(
    r'^(?:tiempo|dificultad|calorias|coccion|temperatura|porciones|raciones|'
    r'personas|comensales|rinde|rendimiento|salen|sale|cantidad|duracion)\b',
  );
  static final RegExp _yieldWords = RegExp(
    r'\b(?:para|rinde\w*|rendimiento|salen?|hacen?|porciones|raciones|cantidad)'
    r'\b[^()]{0,60}',
  );
  static final RegExp _yieldAlone = RegExp(
    r'^\d{1,4} (?:unidades|porciones|raciones|personas|comensales|rebanadas)$',
  );

  /// Verbos con que empieza un paso; los infinitivos se ven por el final.
  static final RegExp _stepStart = RegExp(
    r'^(?:(?:primero|luego|despues|se|en un|en una|por ultimo) |paso \d|'
    r'(?:mezcl(?:a|e|amos)|bat[ae]|batimos|precali?ent\w*|horne\w+|anad[ae]|'
    r'anadimos|agreg\w+|incorpor\w+|amas\w+|coloc\w+|pon|ponga|ponemos|'
    r'tamizamos|derret\w+|derrit\w+|calient\w+|calent\w+|form(?:a|e|amos) |'
    r'deja|deje|dejamos|llev(?:a|e|amos)|introdu\w+|cort(?:a|e|amos)|'
    r'cocin\w+|cuec\w+|cocemos|un[ae] (?:los|las|el|la|todo)|vier\w+|'
    r'vert\w+|integr\w+)\b)',
  );
  static final RegExp _infinitive = RegExp(
    r'^(\w{2,}(?:ar|er|ir)(?:l[oa]s?)?)\b',
  );
  static const Set<String> _notVerbs = {'azucar', 'caviar', 'ginger'};

  static bool isIngredientsHeading(String line) =>
      _isHeading(line, _ingredientsHeading);

  static bool isPreparationHeading(String line) =>
      _isHeading(line, _preparationHeading);

  static bool _isHeading(String line, RegExp pattern) =>
      line.length <= _maxHeading && pattern.hasMatch(plainText(line));

  /// Receta del texto, o `null` si no se reconoce ningún ingrediente.
  static ImportedRecipe? parse(String text) {
    final source = cutText(text, maxLength);
    var section = _Section.intro;
    var hasHeading = false;
    var name = '';
    final ingredients = <ImportedIngredient>[];
    final steps = <String>[];
    final yields = <RecipeYield>[];

    void addIngredients(Iterable<ImportedIngredient> found) =>
        ingredients.addAll(found.take(maxIngredients - ingredients.length));

    final lines = source.split(RegExp(r'\r\n?|\n'));
    // Hasta ese título todo es ingrediente, aunque parezca un verbo («Manjar»).
    final preparationAt = lines.lastIndexWhere(
      (l) =>
          isPreparationHeading(IngredientLineParser.tidy(l).split(':').first),
    );
    for (final (index, raw) in lines.indexed) {
      final stripped = raw.replaceFirst(_chatStamp, '');
      final line = IngredientLineParser.tidy(stripped);
      if (line.isEmpty || WebLink.parse(line) != null) {
        if (section == _Section.preparation) steps.add('');
        continue;
      }
      final step = stripped.replaceAll('*', '').trim();
      final colon = line.indexOf(':');
      final heading = colon < 0 ? line : line.substring(0, colon);
      final rest = colon < 0 ? '' : line.substring(colon + 1).trim();

      if (isIngredientsHeading(heading)) {
        section = _Section.ingredients;
        hasHeading = true;
        _addYield(yields, heading);
        if (rest.isNotEmpty) addIngredients(inlineList(rest));
        continue;
      }
      final startsPreparation = isPreparationHeading(heading);
      if (startsPreparation &&
          (ingredients.isNotEmpty || !plainText(heading).startsWith('como'))) {
        section = _Section.preparation;
        if (rest.isNotEmpty) {
          steps.add(step.substring(step.indexOf(':') + 1).trim());
        }
        continue;
      }

      switch (section) {
        case _Section.intro:
          _addYield(yields, line);
          if (name.isEmpty && !_looksMeasured(line)) {
            name = cleanTitle(line);
          } else if (_looksMeasured(line)) {
            section = _Section.ingredients;
            addIngredients(IngredientLineParser.parse(line));
          }
        case _Section.ingredients:
          if (_details.hasMatch(plainText(line)) || _isYieldLine(line)) {
            _addYield(yields, line);
          } else if (ingredients.isNotEmpty &&
              index > preparationAt &&
              !_looksMeasuredQuick(line) &&
              _isStep(line, strict: !hasHeading)) {
            section = _Section.preparation;
            steps.add(step);
          } else {
            addIngredients(IngredientLineParser.parse(line));
          }
        case _Section.preparation:
          if (RegExp(r'^(?:rinde|salen?|hacen?)\b').hasMatch(plainText(line))) {
            _addYield(yields, line);
          }
          steps.add(step);
      }
    }

    // Sin títulos, una sola coincidencia suelta es casualidad.
    final measured = ingredients.where((i) => i.quantity != null).length;
    if (ingredients.isEmpty || (!hasHeading && measured < 2)) return null;
    return build(
      name: name,
      ingredients: ingredients,
      notes: steps.join('\n'),
      yields: yields,
      sourceUrl: WebLink.find(source)?.toString(),
    );
  }

  /// Junta lo leído de cualquier fuente. Lo que falte queda sin decir.
  static ImportedRecipe build({
    required String name,
    required List<ImportedIngredient> ingredients,
    String? notes,
    List<RecipeYield> yields = const [],
    int? cookMinutes,
    String? sourceUrl,
  }) {
    final preparation = PreparationNotes.clean(notes);
    final chosen =
        yields.where((y) => y.unsureText == null).firstOrNull ??
        yields.firstOrNull;
    final stage = preparation == null
        ? null
        : OvenStage.find(preparation, cookMinutes: cookMinutes);
    return ImportedRecipe(
      name: name,
      unitName: chosen?.unitName,
      expectedYield: chosen?.count,
      unsureYieldText: chosen?.unsureText,
      ingredients: ingredients.take(maxIngredients).toList(),
      stages: [?stage],
      preparationNotes: preparation,
      sourceUrl: sourceUrl,
    );
  }

  /// «Receta de polvorones (24 unidades):» → «Polvorones».
  static String cleanTitle(String raw) {
    final name = IngredientLineParser.tidy(raw)
        .replaceAll(RegExp(r'\([^()]*\)'), ' ')
        .replaceAll(RegExp(r'https?://\S*'), ' ')
        .replaceFirst(
          RegExp(
            r'^(?:receta (?:casera )?(?:de|para)|c[oó]mo (?:hacer|preparar))\s+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        // Emojis y signos del final.
        .replaceFirst(RegExp(r'[^\p{L}\p{N}!?%»")]+$', unicode: true), '')
        .trim();
    if (name.isEmpty) return '';
    final short = cutText(name, _maxTitle).trim();
    return short[0].toUpperCase() + short.substring(1);
  }

  static bool _isYieldLine(String line) {
    final plain = plainText(line);
    return _yieldAlone.hasMatch(plain) ||
        (RegExp(r'^para \d').hasMatch(plain) &&
            RecipeYield.parse(line) != null);
  }

  /// Cuántos salen según un título o un renglón suelto.
  static RecipeYield? yieldIn(String line) {
    final plain = plainText(line);
    final text = _yieldAlone.hasMatch(plain)
        ? plain
        : _yieldWords.firstMatch(plain)?.group(0);
    return text == null ? null : RecipeYield.parse(text);
  }

  static void _addYield(List<RecipeYield> yields, String line) {
    final found = yieldIn(line);
    if (found != null) yields.add(found);
  }

  /// Un renglón corto con su medida.
  static bool _looksMeasured(String line) {
    if (line.length > 100 || _isYieldLine(line)) return false;
    final plain = plainText(line);
    if (_details.hasMatch(plain) || _isStep(line, strict: false)) return false;
    // «25 minutos de horno» no se compra.
    if (RegExp(
      r'^\d+ ?(?:min|hora|grado|dia|persona|porcion)',
    ).hasMatch(plain)) {
      return false;
    }
    return IngredientLineParser.parse(line).any((i) => i.quantity != null);
  }

  /// Bastantes traen cantidad: es la lista de una receta y no otra cosa.
  static bool areMeasured(List<ImportedIngredient> ingredients) {
    final measured = ingredients.where((i) => i.quantity != null).length;
    return measured >= 2 && measured * 3 >= ingredients.length;
  }

  /// Un renglón que explica qué hacer.
  static bool isStep(String line) => _isStep(
    IngredientLineParser.tidy(line).replaceFirst(RegExp(r'^\d{1,2}\s+'), ''),
    strict: false,
  );

  /// [strict]: sin el título de ingredientes, también lo es una frase larga.
  static bool _isStep(String line, {required bool strict}) {
    final plain = plainText(line);
    if (_stepStart.hasMatch(plain)) return true;
    final verb = _infinitive.firstMatch(plain)?.group(1);
    if (verb != null && !_notVerbs.contains(verb)) return true;
    if (line.length > 120) return true;
    return strict && !_looksMeasuredQuick(line) && plain.split(' ').length > 5;
  }

  static bool _looksMeasuredQuick(String line) =>
      IngredientLineParser.parse(line).any((i) => i.quantity != null);

  /// «4 claras, 1,5 tazas de azúcar y sal», todo en un renglón.
  static Iterable<ImportedIngredient> inlineList(String text) sync* {
    final pieces = text
        .split(RegExp(r';|,(?!\d)'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .take(maxIngredients)
        .toList();
    for (final (index, piece) in pieces.indexed) {
      final join = index == pieces.length - 1 && pieces.length > 1
          ? piece.lastIndexOf(RegExp(r'\s[ye]\s'))
          : -1;
      if (join > 0) {
        final left = IngredientLineParser.parse(piece.substring(0, join));
        final right = piece.substring(join + 3);
        if (left.any((i) => i.quantity != null) &&
            right.split(' ').length <= 6) {
          yield* left;
          yield* IngredientLineParser.parse(right);
          continue;
        }
      }
      yield* IngredientLineParser.parse(piece);
    }
  }
}
