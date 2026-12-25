import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';

/// «½ tanda», «1 tanda», «2½ tandas».
String batchesLabel(BuildContext context, double multiplier) {
  final whole = multiplier.floor();
  final half = multiplier > whole ? '½' : '';
  return context.l10n.bakePlanBatches(
    multiplier <= 1 ? 1 : 2,
    '${whole == 0 ? '' : whole}$half',
  );
}
