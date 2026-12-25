import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:recetas/core/core.dart';
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';

class RecipeShareRepositoryImpl implements RecipeShareRepository {
  RecipeShareRepositoryImpl(this._files, this._catalog);

  final RecipeFileDt _files;
  final CatalogDt _catalog;

  @override
  Future<bool> shareRecipe(String versionId, {Rectangle<double>? origin}) =>
      _guard(() async {
        final version = await _catalog.fetchVersionFullStats(versionId);
        // Las recetas de ejemplo usan claves como «polvorones», no archivos.
        final photo = LocalMediaPath.resolve(version!.product.photoKey);
        final path = await _files.createFile(
          RecipeFileDto.fromVersion(version),
          photoPath: photo != null && p.isAbsolute(photo) ? photo : null,
        );
        final shared = await _files.shareFile(path, origin: origin);
        // Si se mandó, queda en temporales hasta la próxima vez: la app que lo
        // recibe puede seguir leyéndolo.
        if (!shared) await discard();
        return shared;
      });

  @override
  Future<ImportedRecipe?> openRecipe() => _guard(() async {
    final path = await _files.pickFile();
    if (path == null) return null;
    final (:recipe, :photoPath) = await _files.readFile(path);
    return recipe.toDomain(photoPath: photoPath);
  });

  @override
  Future<void> discard() => _files.clearTemp();

  /// Traduce cualquier fallo a [RecipeFileException] y no deja temporales.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      try {
        await discard();
      } catch (_) {}
      if (error is RecipeFileException) rethrow;
      throw const RecipeFileException(RecipeFileError.failed);
    }
  }
}
