import 'package:recetas/domain/model/catalog/imported_recipe.dart';
import 'package:recetas/domain/model/catalog/recipe_text_parser.dart';

/// Receta que salió en una búsqueda, ya leída y todavía sin guardar.
class FoundRecipe {
  const FoundRecipe({required this.url, required this.recipe});

  final String url;
  final ImportedRecipe recipe;

  String get name => recipe.name;

  /// `false` si no dice cuánto lleva: traerla así sería traer basura.
  bool get isReadable => RecipeTextParser.areMeasured(recipe.ingredients);

  /// Lo leído en texto, para completarlo a mano. Lleva el enlace al final
  /// porque de ahí sale de dónde vino.
  String get asText => [
    name,
    if (recipe.unsureYieldText case final text?) 'Para $text',
    '',
    'Ingredientes:',
    // «Sal y azúcar» son dos ingredientes con el mismo renglón.
    for (final (index, ingredient) in recipe.ingredients.indexed)
      if (index == 0 ||
          ingredient.originalText != recipe.ingredients[index - 1].originalText)
        ingredient.originalText,
    if (recipe.preparationNotes case final notes?) ...[
      '',
      'Preparación:',
      notes,
    ],
    '',
    url,
  ].join('\n');
}

/// Un tramo de resultados.
class RecipeSearchPage {
  const RecipeSearchPage({required this.recipes, this.nextOffset});

  final List<FoundRecipe> recipes;

  /// Por dónde sigue la búsqueda, o `null` si no hay más.
  final int? nextOffset;
}
