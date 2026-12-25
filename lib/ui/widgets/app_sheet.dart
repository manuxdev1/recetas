import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/ui/theme/theme.dart';

/// Hoja inferior con el mismo marco que `showAppConfirmSheet`, para contenido
/// propio que puede ser más alto que la pantalla.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  final animations = context.animations;
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.tokens.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: animations.sheetIn,
      reverseDuration: animations.sheetOut,
    ),
    builder: (sheetContext) => Container(
      decoration: BoxDecoration(
        color: sheetContext.colors.surface,
        borderRadius: AppRadius.sheetBorder,
        border: Border.all(
          color: sheetContext.colors.outline,
          width: sheetContext.tokens.borderWidth,
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.l16,
        AppSpacing.xl20,
        AppSpacing.l16,
        MediaQuery.paddingOf(sheetContext).bottom + AppSpacing.l16,
      ),
      child: SingleChildScrollView(child: builder(sheetContext)),
    ),
  );
}
