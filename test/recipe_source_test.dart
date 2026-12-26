// Sin `TestWidgetsFlutterBinding`: anula las conexiones reales que hace falta
// abrir contra el servidor local.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/domain/model/catalog/models.dart';

const String _page =
    '<html><head><title>Pan</title></head><body><h1>Pan de maíz</h1>'
    '<h2>Ingredientes</h2><ul><li>250 g de harina</li><li>2 huevos</li></ul>'
    '<h2>Preparación</h2><p>Hornear 30 minutos a 180 °C.</p></body></html>';

void main() {
  late HttpServer server;
  late FutureOr<void> Function(HttpRequest request) handler;
  final requests = <HttpRequest>[];

  setUp(() async {
    requests.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requests.add(request);
      try {
        await handler(request);
        await request.response.close();
      } catch (_) {}
    });
  });
  tearDown(() => server.close(force: true));

  /// Cualquier dirección, con https y todo, llega al servidor local.
  HttpClient localClient() =>
      HttpClient()
        ..connectionFactory = (url, _, _) =>
            Socket.startConnect(InternetAddress.loopbackIPv4, server.port);

  RecipeSourceRepositoryImpl repo({
    HttpClient Function()? client,
    Duration timeout = const Duration(seconds: 5),
    int maxBytes = 200000,
  }) => RecipeSourceRepositoryImpl(
    RecipeWebImplDt(
      createClient: client ?? localClient,
      timeout: timeout,
      maxBytes: maxBytes,
    ),
  );

  void html(HttpRequest request, String body) => request.response
    ..headers.contentType = ContentType.html
    ..write(body);

  Matcher fails(RecipeSourceError error) => throwsA(
    isA<RecipeSourceException>().having((e) => e.error, 'error', error),
  );

  test('lee la receta de un enlace y guarda de dónde salió', () async {
    handler = (r) => html(r, _page);
    final recipe = await repo().read(' http://ejemplo.com/pan ');
    expect(recipe.name, 'Pan de maíz');
    expect(recipe.ingredients, hasLength(2));
    expect(recipe.stages.single.minutes, 30);
    expect(recipe.sourceUrl, 'https://ejemplo.com/pan');
    final headers = requests.single.headers;
    expect(headers.value('user-agent'), contains('Mobile'));
    expect(headers.value('user-agent')!.toLowerCase(), isNot(contains('dart')));
    expect(headers.value('user-agent'), isNot(contains('recetas')));
  });

  test(
    'a Wikilibros le dice qué programa es, sin imitar un navegador',
    () async {
      handler = (r) => html(r, _page);
      const link =
          'https://es.wikibooks.org/wiki/Artes_culinarias/Recetas/Panqu%C3%A9';
      final recipe = await repo().read(link);
      expect(
        requests.single.headers.value('user-agent'),
        'RecipeBookApp/0.1.0',
      );
      // El mismo que da la búsqueda: con él se reconoce la licencia.
      expect(recipe.sourceUrl, link);
      expect(WebLink.isWikibooks(link), isTrue);
      for (final other in [
        'https://ejemplo.com/es.wikibooks.org',
        'https://es.wikibooks.org.ejemplo.com/',
        'https://falsowikibooks.org/',
        '???',
      ]) {
        expect(WebLink.isWikibooks(other), isFalse, reason: other);
      }
    },
  );

  test('sigue el enlace de un mensaje sin receta', () async {
    handler = (r) => html(r, _page);
    final recipe = await repo().read('Mira: https://ejemplo.com/pan. ¡Rica!');
    expect(recipe.name, 'Pan de maíz');
  });

  test('un texto con receta no usa internet aunque traiga enlace', () async {
    handler = (_) {};
    final recipe = await repo().read(
      'Pan\n250 g de harina\n2 huevos\nhttps://ejemplo.com/pan',
    );
    expect(recipe.name, 'Pan');
    expect(recipe.sourceUrl, 'https://ejemplo.com/pan');
    expect(requests, isEmpty);
  });

  test('un texto que no es receta', () {
    expect(
      repo().read('Hola, ¿qué tal?'),
      fails(RecipeSourceError.noRecipeInText),
    );
    expect(repo().read('  '), fails(RecipeSourceError.noRecipeInText));
    expect(
      repo().read('ftp://ejemplo.com/a'),
      fails(RecipeSourceError.noRecipeInText),
    );
  });

  test('sigue redirecciones, también relativas, y siempre por https', () async {
    handler = (r) {
      switch (r.uri.path) {
        case '/a':
          r.response
            ..statusCode = 301
            ..headers.set('location', 'http://otro.com/b');
        case '/b':
          r.response
            ..statusCode = 302
            ..headers.set('location', 'c?x=1');
        default:
          html(r, _page);
      }
    };
    final recipe = await repo().read('https://ejemplo.com/a');
    expect(recipe.sourceUrl, 'https://otro.com/c?x=1');
  });

  for (final (name, location) in [
    ('sin fin', '/otra'),
    ('a un archivo', 'file:///etc/hosts'),
    ('a otra app', 'intent://x#Intent;end'),
    ('rota', 'https://['),
    ('sin destino', null),
  ]) {
    test('redirección $name', () async {
      handler = (r) {
        r.response.statusCode = 302;
        if (location != null) r.response.headers.set('location', location);
      };
      await expectLater(
        repo().read('https://ejemplo.com/a'),
        fails(RecipeSourceError.siteFailed),
      );
      expect(requests.length, lessThanOrEqualTo(6));
    });
  }

  for (final (status, error) in [
    (404, RecipeSourceError.notFound),
    (410, RecipeSourceError.notFound),
    (403, RecipeSourceError.siteFailed),
    (503, RecipeSourceError.siteFailed),
  ]) {
    test('respuesta $status', () {
      handler = (r) => r.response.statusCode = status;
      expect(repo().read('https://ejemplo.com'), fails(error));
    });
  }

  test('algo que no es una página', () {
    handler = (r) => r.response
      ..headers.contentType = ContentType('image', 'jpeg')
      ..add([1, 2, 3]);
    expect(
      repo().read('https://ejemplo.com'),
      fails(RecipeSourceError.notAPage),
    );
  });

  test('una página sin receta', () {
    handler = (r) => html(r, '<h1>Noticias</h1>');
    expect(
      repo().read('https://ejemplo.com'),
      fails(RecipeSourceError.noRecipeInPage),
    );
  });

  test('una página demasiado grande, aunque venga comprimida', () {
    handler = (r) => r.response
      ..headers.contentType = ContentType.html
      ..headers.set('content-encoding', 'gzip')
      ..add(gzip.encode(List.filled(300000, 0x20)));
    expect(
      repo().read('https://ejemplo.com'),
      fails(RecipeSourceError.siteFailed),
    );
  });

  test('un solo límite de tiempo para todo, aunque gotee', () async {
    handler = (r) async {
      r.response
        ..headers.contentType = ContentType.html
        ..bufferOutput = false;
      for (var i = 0; i < 100; i++) {
        r.response.write('<p>hola</p>');
        await r.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    };
    final watch = Stopwatch()..start();
    await expectLater(
      repo(
        timeout: const Duration(milliseconds: 400),
      ).read('https://ejemplo.com'),
      fails(RecipeSourceError.timeout),
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
  });

  test('sin conexión', () {
    handler = (_) {};
    expect(
      repo(
        client: () =>
            HttpClient()
              ..connectionFactory = (_, _, _) =>
                  throw const SocketException('Failed host lookup'),
      ).read('https://ejemplo.com'),
      fails(RecipeSourceError.offline),
    );
  });

  test('un servidor sin https de verdad', () {
    handler = (_) {};
    expect(
      repo(client: HttpClient.new).read('https://127.0.0.1:${server.port}/'),
      fails(RecipeSourceError.siteFailed),
    );
  });

  for (final (name, type, bytes) in [
    ('utf-8', 'text/html; charset=utf-8', utf8.encode(_page)),
    ('latin-1', 'text/html; charset=iso-8859-1', latin1.encode(_page)),
    ('latin-1 sin decirlo', 'text/html', latin1.encode(_page)),
    (
      'latin-1 anunciado como utf-8 solo en la cabecera',
      'text/html',
      latin1.encode(
        _page.replaceFirst('<head>', '<head><meta charset="latin1">'),
      ),
    ),
  ]) {
    test('letras con acento en $name', () async {
      handler = (r) => r.response
        ..headers.set('content-type', type)
        ..add(bytes);
      final recipe = await repo().read('https://ejemplo.com');
      expect(recipe.name, 'Pan de maíz');
    });
  }

  test('un byte suelto roto no estropea los demás acentos', () async {
    handler = (r) => r.response
      ..headers.set('content-type', 'text/html; charset=utf-8')
      ..add([...utf8.encode(_page), 0xff]);
    expect((await repo().read('https://ejemplo.com')).name, 'Pan de maíz');
  });
}
