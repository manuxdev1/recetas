import 'package:flutter/foundation.dart';

/// Al sumar uno, `RecetasBootstrap` desmonta la app y rehace DI. Hace falta tras
/// recuperar una copia: repositorios y ViewModels guardan los datos anteriores.
final ValueNotifier<int> appRestartRequests = ValueNotifier<int>(0);
