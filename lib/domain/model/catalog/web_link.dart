/// Enlaces a páginas web: solo http y https, y siempre se entra por https.
abstract final class WebLink {
  static const int _maxLength = 2000;

  static final RegExp _inText = RegExp(
    r'https?://[^\s<>"]+',
    caseSensitive: false,
  );
  static final RegExp _withoutScheme = RegExp(
    r'^(?:[a-z0-9-]+\.)+[a-z]{2,}(?:[/?#]\S*)?$',
    caseSensitive: false,
  );

  /// Enlace listo para usar, o `null` si [raw] no es la dirección de una página.
  static Uri? parse(String raw) {
    var text = raw.trim();
    if (text.isEmpty || text.length > _maxLength) return null;
    // `Uri` acepta espacios y renglones: juntaría un enlace con lo que lo siga.
    if (text.contains(RegExp(r'\s'))) return null;
    if (_withoutScheme.hasMatch(text)) text = 'https://$text';
    final uri = Uri.tryParse(text);
    return uri == null ? null : secure(uri);
  }

  /// Pasa a https y quita usuario y clave; `null` si no es una página.
  static Uri? secure(Uri uri) {
    if (!(uri.isScheme('http') || uri.isScheme('https'))) return null;
    if (uri.host.isEmpty || uri.host.contains('%')) return null;
    final secured = uri.isScheme('https')
        ? uri
        : uri.replace(scheme: 'https', port: uri.port == 80 ? 443 : uri.port);
    return secured.userInfo.isEmpty ? secured : secured.replace(userInfo: '');
  }

  /// Página de Wikilibros: su licencia obliga a nombrarla.
  static bool isWikibooks(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host == 'wikibooks.org' || host.endsWith('.wikibooks.org');
  }

  /// Primer enlace dentro de un mensaje.
  static Uri? find(String text) {
    final whole = parse(text);
    if (whole != null) return whole;
    final match = _inText.firstMatch(text)?.group(0);
    if (match == null) return null;
    return parse(match.replaceFirst(RegExp(r'[.,;:!?)\]»”*_]+$'), ''));
  }
}
