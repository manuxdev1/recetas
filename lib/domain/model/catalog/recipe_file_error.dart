/// Motivo por el que no se pudo compartir o abrir una receta.
enum RecipeFileError {
  /// El archivo no es una receta de Recetas o está dañado.
  invalidFile,

  /// Es una copia de seguridad, no una receta.
  backupFile,

  /// La receta viene de una versión más nueva de la app.
  newerVersion,

  /// Cualquier otro fallo (espacio, permisos).
  failed,
}

class RecipeFileException implements Exception {
  const RecipeFileException(this.error);

  final RecipeFileError error;

  @override
  String toString() => 'RecipeFileException(${error.name})';
}
