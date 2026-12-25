import 'package:recetas/domain/model/catalog/models.dart';

/// Recetas que vienen de fuera: de una página web o de un texto copiado.
abstract class RecipeSourceRepository {
  /// Reconoce si [input] es un enlace o el texto de una receta y la lee, sin
  /// guardar nada. Los fallos salen como [RecipeSourceException].
  Future<ImportedRecipe> read(String input);
}
