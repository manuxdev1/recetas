import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel del buscador de recetas en internet.
class RecipeSearchViewModel extends BaseViewModel with NavigatorMixin {
  RecipeSearchViewModel(this._search, this._catalog) {
    _catalogSub = _catalog.watchChanges.listen((_) => unawaited(_countOwned()));
  }

  final RecipeSearchRepository _search;
  final CatalogRepository _catalog;
  late final StreamSubscription<void> _catalogSub;

  String _term = '';
  List<FoundRecipe> _results = const [];
  Map<FoundRecipe, ({int have, int total})> _owned = const {};
  int? _nextOffset;
  bool _isSearching = false;
  RecipeSourceError? _problem;

  /// Sube con cada búsqueda: lo que llegue de una anterior ya no vale.
  int _request = 0;

  /// Lo que se está buscando o se buscó; vacío antes de empezar.
  String get term => _term;
  List<FoundRecipe> get results => _results;
  bool get isSearching => _isSearching;
  RecipeSourceError? get problem => _problem;
  bool get hasMore => _nextOffset != null;

  /// Cuántos ingredientes alcanzan, con la misma cuenta de la revisión.
  ({int have, int total})? ownedOf(FoundRecipe recipe) => _owned[recipe];

  Future<void> search(String term) async {
    final wanted = term.trim();
    if (wanted.isEmpty) return;
    _term = wanted;
    _results = const [];
    _owned = const {};
    await _load(0);
  }

  Future<void> searchMore() async {
    final offset = _nextOffset;
    if (_isSearching || offset == null) return;
    await _load(offset);
  }

  Future<void> retry() => _results.isEmpty ? search(_term) : searchMore();

  Future<void> _load(int offset) async {
    final request = ++_request;
    _nextOffset = offset;
    _isSearching = true;
    _problem = null;
    notifyListeners();
    try {
      final page = await _search.search(_term, offset: offset);
      if (disposed || request != _request) return;
      final known = {for (final r in _results) r.url};
      _results = [
        ..._results,
        for (final r in page.recipes)
          if (known.add(r.url)) r,
      ];
      _nextOffset = page.nextOffset;
      await _countOwned();
    } on RecipeSourceException catch (e) {
      if (disposed || request != _request) return;
      _problem = e.error;
    }
    if (disposed || request != _request) return;
    _isSearching = false;
    notifyListeners();
  }

  void cancel() {
    if (!_isSearching) return;
    _request++;
    _search.cancel();
    _isSearching = false;
    if (_results.isEmpty) {
      _term = '';
      _nextOffset = null;
    }
    notifyListeners();
  }

  Future<void> _countOwned() async {
    if (_results.isEmpty) return;
    final results = _results;
    try {
      final supplies = await _catalog.getAllSupplies();
      final conversions = await _catalog.getConversionsBySupplyIds([
        for (final s in supplies) s.id,
      ]);
      if (disposed || !identical(results, _results)) return;
      _owned = {
        // Sin insumos anotados «0 de 6» no dice nada.
        if (supplies.isNotEmpty)
          for (final found in results)
            if (found.isReadable)
              found: _count(
                RecipeImportReview(
                  ingredients: found.recipe.ingredients,
                  supplies: supplies,
                  conversions: conversions,
                ),
              ),
      };
      notifyListeners();
    } catch (_) {
      // Es solo una pista: la búsqueda sirve igual sin ella.
    }
  }

  static ({int have, int total}) _count(RecipeImportReview review) =>
      (have: review.enoughCount, total: review.lines.length);

  void openRecipe(FoundRecipe found) =>
      navigationService.navigateToRecipeImportView(recipe: found.recipe);

  /// Para completar a mano la que no se puede leer bien.
  void openAsText(FoundRecipe found) =>
      navigationService.navigateToRecipePasteView(initialText: found.asText);

  void goBack() => navigationService.back();

  @override
  void dispose() {
    _catalogSub.cancel();
    if (_isSearching) _search.cancel();
    super.dispose();
  }
}
