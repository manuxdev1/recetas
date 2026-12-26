import 'package:recetas/domain/model/catalog/models.dart';

/// Busca recetas en internet sin guardar nada.
abstract class RecipeSearchRepository {
  /// Resultados de [term] desde [offset]. Lo ya buscado en esta sesión no se
  /// vuelve a pedir. Los fallos salen como [RecipeSourceException].
  Future<RecipeSearchPage> search(String term, {int offset = 0});

  /// Deja de esperar la búsqueda en marcha.
  void cancel();
}
