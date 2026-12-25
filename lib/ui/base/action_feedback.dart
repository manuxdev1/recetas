import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';

/// Espera una acción del ViewModel y, si devuelve `false`, avisa que no se pudo.
Future<void> warnIfFailed(BuildContext context, Future<bool> action) async {
  final message = context.l10n.orderActionError;
  final messenger = ScaffoldMessenger.of(context);
  if (await action) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
