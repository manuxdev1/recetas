/// Motivo por el que no se pudo hacer o recuperar una copia.
enum BackupError {
  /// Solo hay datos de ejemplo: no hay nada propio que guardar.
  onlySampleData,

  /// El archivo no es una copia de Recetas o está dañado.
  invalidFile,

  /// Es una receta compartida, no una copia.
  recipeFile,

  /// La copia viene de una versión más nueva de la app.
  newerVersion,

  /// Cualquier otro fallo (espacio, permisos). Los datos actuales no cambian.
  failed,
}

class BackupException implements Exception {
  const BackupException(this.error);

  final BackupError error;

  @override
  String toString() => 'BackupException(${error.name})';
}

/// Lo que se le muestra al usuario antes de recuperar una copia ya revisada.
class BackupInfo {
  const BackupInfo({required this.createdAt});

  final DateTime createdAt;
}
