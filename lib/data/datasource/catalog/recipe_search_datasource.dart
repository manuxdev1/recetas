import 'package:recetas/data/model/catalog/models.dart';

/// Contrato para buscar recetas en internet.
abstract class RecipeSearchDt {
  /// Busca [term] y devuelve los resultados desde [offset]. Corta la búsqueda
  /// que estuviera en marcha.
  Future<RecipeSearchDto> search(String term, {int offset = 0});

  /// Corta la conexión para no seguir gastando datos.
  void cancel();
}
