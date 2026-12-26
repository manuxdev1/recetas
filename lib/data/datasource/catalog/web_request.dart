import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:recetas/domain/model/catalog/models.dart';

/// Lo que comparten las consultas a internet: límites y motivos de fallo.
abstract final class WebRequest {
  /// Nombre genérico y versión, sin ningún dato de quien hizo o usa la app.
  static const String appAgent = 'RecipeBookApp/0.1.0';

  /// Hace la consulta y siempre cierra [client]. [timeout] es para todo.
  static Future<T> run<T>(
    HttpClient client,
    Duration timeout,
    Future<T> Function() request,
  ) async {
    try {
      return await request().timeout(timeout);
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

  /// Cuenta lo ya descomprimido: una página pequeña puede inflarse mucho.
  static Future<List<int>> readBody(
    HttpClientResponse response,
    int maxBytes,
  ) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytes.add(chunk);
      if (bytes.length > maxBytes) {
        throw const RecipeSourceException(RecipeSourceError.siteFailed);
      }
    }
    return bytes.takeBytes();
  }
}
