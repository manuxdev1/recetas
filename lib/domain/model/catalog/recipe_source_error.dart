/// Motivo por el que no se pudo traer una receta de un enlace o de un texto.
enum RecipeSourceError {
  /// No hay conexión o la dirección no existe.
  offline,

  /// La página tardó demasiado.
  timeout,

  /// La página ya no está.
  notFound,

  /// La página no dejó leerla (error, permisos, tamaño).
  siteFailed,

  /// El enlace lleva a una foto, un video o un documento.
  notAPage,

  /// El sitio pide esperar un momento antes de volver a preguntar.
  busy,

  noRecipeInPage,
  noRecipeInText,

  /// Cualquier otro fallo.
  failed,
}

class RecipeSourceException implements Exception {
  const RecipeSourceException(this.error);

  final RecipeSourceError error;

  @override
  String toString() => 'RecipeSourceException(${error.name})';
}
