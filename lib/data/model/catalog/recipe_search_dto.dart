import 'dart:convert';

import 'package:recetas/data/model/catalog/wiki_recipe_dto.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// Respuesta de la búsqueda de Wikilibros: cada resultado trae el texto de su
/// página, así que verlo no cuesta otra consulta.
class RecipeSearchDto {
  const RecipeSearchDto._(this.recipes, this.nextOffset);

  final List<WikiRecipeDto> recipes;
  final int? nextOffset;

  /// Códigos de error del sitio que se arreglan esperando.
  static final RegExp _busy = RegExp('busy|ratelimit|maxlag|readonly');

  factory RecipeSearchDto.fromBody(String body) {
    final Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException {
      throw const RecipeSourceException(RecipeSourceError.siteFailed);
    }
    if (json is! Map<String, Object?>) {
      throw const RecipeSourceException(RecipeSourceError.siteFailed);
    }
    if (json['error'] case final error?) {
      final code = error is Map ? '${error['code']}' : '';
      throw RecipeSourceException(
        _busy.hasMatch(code)
            ? RecipeSourceError.busy
            : RecipeSourceError.siteFailed,
      );
    }
    // Sin resultados no viene `query`.
    final pages = switch (json['query']) {
      null => const <Object?>[],
      {'pages': final List<Object?> pages} => pages,
      _ => throw const RecipeSourceException(RecipeSourceError.siteFailed),
    };
    final found = <(int, WikiRecipeDto)>[];
    for (final page in pages) {
      if (page case {
        'title': final String title,
        'index': final int index,
        'revisions': [{'slots': {'main': {'content': final String text}}}, ...],
      }) {
        final recipe = WikiRecipeDto.fromWikitext(title, text);
        if (recipe != null) found.add((index, recipe));
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return RecipeSearchDto._(
      [for (final (_, recipe) in found) recipe],
      switch (json['continue']) {
        {'gsroffset': final int offset} => offset,
        _ => null,
      },
    );
  }

  RecipeSearchPage toDomain() => RecipeSearchPage(
    recipes: [for (final recipe in recipes) recipe.toDomain()],
    nextOffset: nextOffset,
  );
}
