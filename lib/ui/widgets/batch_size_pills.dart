import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/motion/pressable.dart';

/// Qué tan grande se hornea una receta, con las unidades que salen.
class BatchSizePills extends StatelessWidget {
  const BatchSizePills({
    super.key,
    required this.baseYield,
    required this.selected,
    required this.onChanged,
  });

  final int baseYield;
  final double selected;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, multiplier) in BakeScale.options.indexed) ...[
          if (i > 0) horizontalSpaceS,
          Expanded(
            child: _MultiplierPill(
              multiplier: multiplier,
              expectedUnits: BakeScale.unitsFor(baseYield, multiplier),
              selected: selected == multiplier,
              onTap: () => onChanged(multiplier),
            ),
          ),
        ],
      ],
    );
  }
}

class _MultiplierPill extends StatelessWidget {
  const _MultiplierPill({
    required this.multiplier,
    required this.expectedUnits,
    required this.selected,
    required this.onTap,
  });

  final double multiplier;
  final int expectedUnits;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final animations = context.animations;

    final label = switch (multiplier) {
      0.5 => l10n.bakeMultiplierHalf,
      1.0 => l10n.bakeMultiplierOne,
      1.5 => l10n.bakeMultiplierOneHalf,
      _ => l10n.bakeMultiplierDouble,
    };

    final bg = selected ? tokens.chipSelectedBg : colors.surface;
    final fg = selected ? tokens.chipSelectedFg : colors.onSurface;

    return Pressable(
      onTap: onTap,
      effect: PressableEffect.scale,
      pressedScale: AppAnimations.pressedScaleChip,
      hasShadow: false,
      borderRadius: AppRadius.pillBorder,
      semanticLabel: '$label ($expectedUnits ${l10n.unitShort})',
      child: AnimatedContainer(
        duration: animations.quick,
        curve: animations.quickCurve,
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouch48),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.pillBorder,
          border: Border.all(color: colors.outline, width: tokens.borderWidth),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: AppTextStyles.style(
                size: 14,
                weight: FontWeight.w800,
                height: 1.1,
                color: fg,
              ),
            ),
            Text(
              l10n.unitsShortCount(expectedUnits),
              style: AppTextStyles.style(
                size: 11,
                weight: FontWeight.w400,
                height: 1.1,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
