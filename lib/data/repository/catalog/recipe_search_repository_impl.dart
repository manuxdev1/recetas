import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';

class RecipeSearchRepositoryImpl implements RecipeSearchRepository {
  RecipeSearchRepositoryImpl(this._search);

  final RecipeSearchDt _search;

  static const int _maxTerm = 60;
  static const int _maxPages = 40;

  /// Vive mientras la app está abierta; la más vieja sale primero.
  final Map<(String, int), RecipeSearchPage> _pages = {};

  @override
  Future<RecipeSearchPage> search(String term, {int offset = 0}) async {
    final words = _clean(term);
    if (words.isEmpty) return const RecipeSearchPage(recipes: []);
    final key = (words, offset);
    if (_pages[key] case final known?) {
      _search.cancel();
      return known;
    }
    try {
      final page = (await _search.search(words, offset: offset)).toDomain();
      if (_pages.length >= _maxPages) _pages.remove(_pages.keys.first);
      return _pages[key] = page;
    } on RecipeSourceException {
      rethrow;
    } catch (_) {
      throw const RecipeSourceException(RecipeSourceError.failed);
    }
  }

  @override
  void cancel() => _search.cancel();

  /// Solo palabras: comillas, guiones o «OR» son órdenes para el buscador.
  static String _clean(String term) => cutText(
    term
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ')
        .trim()
        .replaceFirst(RegExp(r'^recetas? (?:de |para )?'), ''),
    _maxTerm,
  ).trim();
}
