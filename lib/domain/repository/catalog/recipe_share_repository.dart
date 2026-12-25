import 'dart:math';

import 'package:recetas/domain/model/catalog/models.dart';

/// Mandar una receta a otro teléfono y abrir la que llega, sin servidor. Los
/// fallos salen como [RecipeFileException].
abstract class RecipeShareRepository {
  /// Arma el archivo de la versión y abre la hoja del sistema. `false` si se
  /// cerró sin elegir destino.
  Future<bool> shareRecipe(String versionId, {Rectangle<double>? origin});

  /// Deja elegir un archivo y lo lee sin guardar nada. `null` si no eligió.
  Future<ImportedRecipe?> openRecipe();

  /// Borra los temporales de la receta abierta.
  Future<void> discard();
}
