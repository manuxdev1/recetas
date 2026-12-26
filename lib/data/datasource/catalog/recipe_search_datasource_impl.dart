import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/datasource/catalog/web_request.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// Recetario de Wikilibros en español. Una sola consulta trae los resultados
/// con el texto de cada receta: abrir una ya no gasta más datos.
class RecipeSearchImplDt implements RecipeSearchDt {
  RecipeSearchImplDt({
    this.createClient = HttpClient.new,
    this.timeout = const Duration(seconds: 20),
    this.maxBytes = 1024 * 1024,
  });

  final HttpClient Function() createClient;
  final Duration timeout;
  final int maxBytes;

  static const int _pageSize = 10;

  /// Solo páginas con la plantilla de receta: deja fuera los índices y los
  /// artículos. `prefix` tiene que ir al final.
  static const String _onlyRecipes =
      'hastemplate:"Artes culinarias/Datos de receta" '
      'prefix:Artes culinarias/Recetas/';

  static const int _defaultWaitSeconds = 10;
  static const int _maxWaitSeconds = 120;

  HttpClient? _current;

  /// El sitio pidió no volver a preguntar antes de esta hora.
  DateTime? _waitUntil;

  @override
  Future<RecipeSearchDto> search(String term, {int offset = 0}) async {
    cancel();
    if (_waitUntil?.isAfter(DateTime.now()) ?? false) {
      throw const RecipeSourceException(RecipeSourceError.busy);
    }
    final client = createClient()..userAgent = WebRequest.appAgent;
    _current = client;
    try {
      return await WebRequest.run(
        client,
        timeout,
        () => _fetch(client, _url(term, offset)),
      );
    } finally {
      if (identical(_current, client)) _current = null;
    }
  }

  @override
  void cancel() {
    _current?.close(force: true);
    _current = null;
  }

  static Uri _url(String term, int offset) =>
      Uri.https('es.wikibooks.org', '/w/api.php', {
        'action': 'query',
        'format': 'json',
        'formatversion': '2',
        'generator': 'search',
        'gsrsearch': '$term $_onlyRecipes',
        'gsrnamespace': '0',
        'gsrlimit': '$_pageSize',
        'gsroffset': '$offset',
        'gsrprop': '',
        'prop': 'revisions',
        'rvprop': 'content',
        'rvslots': 'main',
      });

  Future<RecipeSearchDto> _fetch(HttpClient client, Uri url) async {
    final request = await client.getUrl(url);
    request.followRedirects = false;
    // `HttpClient` ya pide y abre las respuestas comprimidas.
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close();
    final status = response.statusCode;
    if (status == HttpStatus.tooManyRequests ||
        status == HttpStatus.serviceUnavailable) {
      _waitUntil = DateTime.now().add(
        Duration(seconds: _waitSeconds(response)),
      );
      throw const RecipeSourceException(RecipeSourceError.busy);
    }
    if (status != HttpStatus.ok) {
      throw const RecipeSourceException(RecipeSourceError.siteFailed);
    }
    final bytes = await WebRequest.readBody(response, maxBytes);
    return _parse(bytes);
  }

  static int _waitSeconds(HttpClientResponse response) {
    final asked = int.tryParse(
      response.headers.value(HttpHeaders.retryAfterHeader) ?? '',
    );
    return (asked ?? _defaultWaitSeconds).clamp(1, _maxWaitSeconds);
  }

  /// En otro hilo para no trabar la pantalla.
  static Future<RecipeSearchDto> _parse(List<int> bytes) => Isolate.run(
    () => RecipeSearchDto.fromBody(utf8.decode(bytes, allowMalformed: true)),
  );
}
