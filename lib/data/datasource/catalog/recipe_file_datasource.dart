import 'dart:math';

import 'package:recetas/data/model/catalog/models.dart';

/// Contrato del archivo de una receta: armarlo, enviarlo, elegirlo y leerlo.
abstract class RecipeFileDt {
  /// Entrada que identifica al archivo de una receta.
  static const String recipeEntry = 'receta.json';

  /// Arma el `.zip` en temporales y devuelve su ruta. Si [photoPath] no se
  /// puede leer, va sin foto.
  Future<String> createFile(RecipeFileDto recipe, {String? photoPath});

  /// `false` si se cerró la hoja del sistema sin elegir destino.
  Future<bool> shareFile(String path, {Rectangle<double>? origin});

  Future<String?> pickFile();

  /// Revisa y lee el archivo; deja la foto, si trae, en temporales.
  Future<({RecipeFileDto recipe, String? photoPath})> readFile(String path);

  Future<void> clearTemp();
}
