import 'dart:math';

import 'package:flutter/widgets.dart';

/// Lugar que ocupa [context] en pantalla: en iPad la hoja del sistema para
/// compartir sale desde ahí.
Rectangle<double> shareOriginOf(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  final corner = box.localToGlobal(Offset.zero);
  return Rectangle(corner.dx, corner.dy, box.size.width, box.size.height);
}
