/// Contrato para leer una página web.
abstract class RecipeWebDt {
  /// Descarga la página y dice en qué dirección terminó.
  Future<({String html, Uri url})> fetchPage(Uri url);
}
