import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/domain/model/catalog/models.dart';

class RecipeWebImplDt implements RecipeWebDt {
  RecipeWebImplDt({
    this.createClient = HttpClient.new,
    this.timeout = const Duration(seconds: 15),
    this.maxBytes = 5 * 1024 * 1024,
  });

  final HttpClient Function() createClient;

  /// Para todo el recorrido, no para cada paso.
  final Duration timeout;
  final int maxBytes;

  static const int _maxRedirects = 5;

  /// Navegador genérico: hay páginas que rechazan lo que no conocen.
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36';

  @override
  Future<({String html, Uri url})> fetchPage(Uri url) async {
    final client = createClient()..userAgent = _userAgent;
    try {
      return await _fetch(client, url).timeout(timeout);
    } on RecipeSourceException {
      rethrow;
    } on TimeoutException {
      throw const RecipeSourceException(RecipeSourceError.timeout);
    } on SocketException {
      throw const RecipeSourceException(RecipeSourceError.offline);
    } catch (_) {
      throw const RecipeSourceException(RecipeSourceError.siteFailed);
    } finally {
      client.close(force: true);
    }
  }

  Future<({String html, Uri url})> _fetch(HttpClient client, Uri start) async {
    var url = start;
    // A mano, para revisar cada salto antes de darlo.
    for (var hops = 0; hops <= _maxRedirects; hops++) {
      final request = await client.getUrl(url);
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.acceptHeader, 'text/html,application/xhtml+xml')
        ..set(HttpHeaders.acceptLanguageHeader, 'es,en;q=0.5');
      final response = await request.close();
      final status = response.statusCode;
      if (status >= 300 && status < 400) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        final next = location == null
            ? null
            : WebLink.secure(url.resolve(location));
        if (next == null) break;
        url = next;
        continue;
      }
      if (status == HttpStatus.notFound || status == HttpStatus.gone) {
        throw const RecipeSourceException(RecipeSourceError.notFound);
      }
      if (status != HttpStatus.ok) break;
      final type = response.headers.contentType;
      if (type != null && !type.mimeType.contains('html')) {
        throw const RecipeSourceException(RecipeSourceError.notAPage);
      }
      return (
        html: _decode(await _read(response), type?.charset),
        url: url.removeFragment(),
      );
    }
    throw const RecipeSourceException(RecipeSourceError.siteFailed);
  }

  /// Cuenta lo ya descomprimido: una página pequeña puede inflarse mucho.
  Future<List<int>> _read(HttpClientResponse response) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytes.add(chunk);
      if (bytes.length > maxBytes) {
        throw const RecipeSourceException(RecipeSourceError.siteFailed);
      }
    }
    return bytes.takeBytes();
  }

  /// Casi todo es utf-8, lo diga o no; lo demás, el latino de Windows.
  static String _decode(List<int> bytes, String? charset) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      final head = latin1.decode(bytes.take(2048).toList()).toLowerCase();
      final declared =
          charset?.toLowerCase() ??
          RegExp(
            r'charset\s{0,5}=\s{0,5}["\x27]?([a-z0-9-]+)',
          ).firstMatch(head)?.group(1);
      if (declared == 'utf-8' || declared == 'utf8') {
        return utf8.decode(bytes, allowMalformed: true);
      }
      return String.fromCharCodes([
        for (final byte in bytes) _windows1252[byte] ?? byte,
      ]);
    }
  }

  /// Los signos de Windows que en latin-1 son caracteres de control.
  static const Map<int, int> _windows1252 = {
    0x80: 0x20ac,
    0x85: 0x2026,
    0x91: 0x2018,
    0x92: 0x2019,
    0x93: 0x201c,
    0x94: 0x201d,
    0x95: 0x2022,
    0x96: 0x2013,
    0x97: 0x2014,
  };
}
