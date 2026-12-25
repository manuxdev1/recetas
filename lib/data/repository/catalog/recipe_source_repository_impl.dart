import 'dart:isolate';

import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';

class RecipeSourceRepositoryImpl implements RecipeSourceRepository {
  RecipeSourceRepositoryImpl(this._web);

  final RecipeWebDt _web;

  @override
  Future<ImportedRecipe> read(String input) async {
    try {
      final link = WebLink.parse(input);
      if (link != null) return await _readPage(link);
      // Un texto con la receta completa no necesita internet, aunque diga de
      // qué página salió.
      final recipe = RecipeTextParser.parse(input);
      if (recipe != null) return recipe;
      final mentioned = WebLink.find(input);
      if (mentioned != null) return await _readPage(mentioned);
      throw const RecipeSourceException(RecipeSourceError.noRecipeInText);
    } on RecipeSourceException {
      rethrow;
    } catch (_) {
      throw const RecipeSourceException(RecipeSourceError.failed);
    }
  }

  Future<ImportedRecipe> _readPage(Uri link) async {
    final (:html, :url) = await _web.fetchPage(link);
    return await _parse(html, '$url') ??
        (throw const RecipeSourceException(RecipeSourceError.noRecipeInPage));
  }

  /// En otro hilo: una página de varios megas no debe trabar la pantalla.
  static Future<ImportedRecipe?> _parse(String html, String url) =>
      Isolate.run(() => RecipePageDto.fromHtml(html)?.toDomain(sourceUrl: url));
}
