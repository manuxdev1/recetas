// Sin `TestWidgetsFlutterBinding`: anula las conexiones reales que hace falta
// abrir contra el servidor local.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/data/datasource/catalog/datasources.dart';
import 'package:recetas/data/repository/catalog/repositories.dart';
import 'package:recetas/domain/model/catalog/models.dart';

String _body(List<String> names, {int? next}) => jsonEncode({
  if (next != null) 'continue': {'gsroffset': next, 'continue': 'gsroffset||'},
  'query': {
    'pages': [
      for (final (index, name) in names.indexed)
        {
          'title': 'Artes culinarias/Recetas/$name',
          'index': index + 1,
          'revisions': [
            {
              'slots': {
                'main': {
                  'content':
                      '{{Artes culinarias/Datos de receta|ingredientes =\n'
                      '* 1 kg de harina\n* 2 huevos\n|procedimiento = x}}',
                },
              },
            },
          ],
        },
    ],
  },
});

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

  HttpClient localClient() =>
      HttpClient()
        ..connectionFactory = (url, _, _) =>
            Socket.startConnect(InternetAddress.loopbackIPv4, server.port);

  RecipeSearchRepositoryImpl repo({
    HttpClient Function()? client,
    Duration timeout = const Duration(seconds: 5),
    int maxBytes = 200000,
  }) => RecipeSearchRepositoryImpl(
    RecipeSearchImplDt(
      createClient: client ?? localClient,
      timeout: timeout,
      maxBytes: maxBytes,
    ),
  );

  void json(HttpRequest request, String body) => request.response
    ..headers.contentType = ContentType.json
    ..write(body);

  Matcher fails(RecipeSourceError error) => throwsA(
    isA<RecipeSourceException>().having((e) => e.error, 'error', error),
  );

  List<String> names(RecipeSearchPage page) => [
    for (final r in page.recipes) r.name,
  ];

  test('una sola consulta trae las recetas ya leídas', () async {
    handler = (r) => json(r, _body(['Pan', 'Flan'], next: 10));
    final page = await repo().search('  Pan ');
    expect(names(page), ['Pan', 'Flan']);
    expect(page.nextOffset, 10);
    expect(page.recipes.first.recipe.ingredients, hasLength(2));
    final request = requests.single;
    final query = request.uri.queryParameters;
    expect(
      query['gsrsearch'],
      'pan hastemplate:"Artes culinarias/Datos de receta" '
      'prefix:Artes culinarias/Recetas/',
    );
    expect(query['gsrlimit'], '10');
    expect(request.headers.value('accept-encoding'), contains('gzip'));
    // Nada que diga quién hizo la app ni quién la usa.
    expect(request.headers.value('user-agent'), 'RecipeBookApp/0.1.0');
    expect(request.headers.value('cookie'), isNull);
    expect(request.headers.value('referer'), isNull);
  });

  test('lo que escribe nunca es una orden para el buscador', () async {
    handler = (r) => json(r, '{}');
    final search = repo();
    for (final (typed, sent) in [
      ('"pan" -sal OR intitle:flan', 'pan sal or intitle flan'),
      ('Receta de panqué', 'panqué'),
      ('a' * 500, 'a' * 60),
    ]) {
      await search.search(typed);
      expect(
        requests.last.uri.queryParameters['gsrsearch'],
        startsWith('$sent hastemplate'),
      );
    }
    requests.clear();
    expect((await search.search(' ¿? ')).recipes, isEmpty);
    expect(requests, isEmpty);
  });

  test('sigue desde donde quedó y no repite lo ya buscado', () async {
    handler = (r) => json(
      r,
      r.uri.queryParameters['gsroffset'] == '0'
          ? _body(['Pan'], next: 10)
          : _body(['Bollo']),
    );
    final search = repo();
    final first = await search.search('pan');
    final second = await search.search('pan', offset: first.nextOffset!);
    expect(names(second), ['Bollo']);
    expect(second.nextOffset, isNull);
    expect(names(await search.search('PAN')), ['Pan']);
    expect(requests, hasLength(2));
  });

  test('lee respuestas comprimidas', () async {
    handler = (r) => r.response
      ..headers.contentType = ContentType.json
      ..headers.set('content-encoding', 'gzip')
      ..add(gzip.encode(utf8.encode(_body(['Panqué']))));
    expect(names(await repo().search('panqué')), ['Panqué']);
  });

  for (final (name, body, error) in [
    ('a medias', '{"query":{"pages":[', RecipeSourceError.siteFailed),
    ('de otra cosa', '<html></html>', RecipeSourceError.siteFailed),
    (
      'con un error',
      '{"error":{"code":"internal_api_error"}}',
      RecipeSourceError.siteFailed,
    ),
    (
      'ocupada',
      '{"error":{"code":"cirrussearch-too-busy-error"}}',
      RecipeSourceError.busy,
    ),
  ]) {
    test('respuesta $name: falla y no queda guardada', () async {
      handler = (r) => json(r, body);
      final search = repo();
      await expectLater(search.search('pan'), fails(error));
      handler = (r) => json(r, _body(['Pan']));
      expect(names(await search.search('pan')), ['Pan']);
    });
  }

  test('si pide esperar, no vuelve a preguntar hasta entonces', () async {
    handler = (r) => r.response
      ..statusCode = 429
      ..headers.set('retry-after', '1')
      ..write('You are making too many requests');
    final search = repo();
    await expectLater(search.search('pan'), fails(RecipeSourceError.busy));
    await expectLater(search.search('flan'), fails(RecipeSourceError.busy));
    expect(requests, hasLength(1));
    handler = (r) => json(r, _body(['Pan']));
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(names(await search.search('pan')), ['Pan']);
  });

  test('otro fallo del sitio', () {
    handler = (r) => r.response.statusCode = 500;
    expect(repo().search('pan'), fails(RecipeSourceError.siteFailed));
  });

  test('demasiado grande, aunque venga comprimida', () {
    handler = (r) => r.response
      ..headers.contentType = ContentType.json
      ..headers.set('content-encoding', 'gzip')
      ..add(gzip.encode(List.filled(300000, 0x20)));
    expect(repo().search('pan'), fails(RecipeSourceError.siteFailed));
  });

  test('tarda demasiado', () async {
    final hold = Completer<void>();
    handler = (_) => hold.future;
    await expectLater(
      repo(timeout: const Duration(milliseconds: 200)).search('pan'),
      fails(RecipeSourceError.timeout),
    );
    hold.complete();
  });

  test('sin conexión', () {
    handler = (_) {};
    expect(
      repo(
        client: () =>
            HttpClient()
              ..connectionFactory = (_, _, _) =>
                  throw const SocketException('Failed host lookup'),
      ).search('pan'),
      fails(RecipeSourceError.offline),
    );
  });

  for (final (name, stop) in [
    ('cancelar', (RecipeSearchRepositoryImpl s) => s.cancel()),
    (
      'buscar otra cosa',
      (RecipeSearchRepositoryImpl s) => s.search('flan').ignore(),
    ),
  ]) {
    test('$name corta la conexión de la búsqueda anterior', () async {
      // Un servidor a mano: `HttpServer` no avisa de que le colgaron.
      final raw = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(raw.close);
      final arrived = Completer<void>();
      final hungUp = Completer<void>();
      raw.listen((socket) {
        if (arrived.isCompleted) return;
        socket.listen(
          (_) {
            socket.write('HTTP/1.1 200 OK\r\ncontent-length: 999\r\n\r\n{');
            if (!arrived.isCompleted) arrived.complete();
          },
          // Colgar de golpe llega como error; con calma, como fin.
          onError: (_) => hungUp.complete(),
          onDone: () => hungUp.isCompleted ? null : hungUp.complete(),
        );
        socket.done.ignore();
      });
      final search = repo(
        client: () =>
            HttpClient()
              ..connectionFactory = (_, _, _) =>
                  Socket.startConnect(InternetAddress.loopbackIPv4, raw.port),
      );
      final old = expectLater(
        search.search('pan'),
        throwsA(isA<RecipeSourceException>()),
      );
      await arrived.future;
      stop(search);
      await old.timeout(const Duration(seconds: 3));
      await hungUp.future.timeout(const Duration(seconds: 3));
    });
  }
}
