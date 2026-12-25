import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_chip.dart';
import 'package:recetas/ui/widgets/app_icon.dart';
import 'package:recetas/ui/widgets/app_stepper.dart';
import 'package:recetas/ui/widgets/app_text_field.dart';
import 'package:recetas/ui/widgets/motion/pressable.dart';
import 'package:recetas/ui/widgets/numeric_keypad.dart';

/// Campos de una compra por envases: cuántos son, cuánto trae cada uno y el
/// total. Los comparten la hoja de precio por envase y el comparador.
class PackageOfferFields extends StatelessWidget {
  const PackageOfferFields({
    super.key,
    required this.offer,
    required this.onChanged,
    required this.units,
    this.usdRate,
  });

  final PackageOffer offer;
  final ValueChanged<PackageOffer> onChanged;
  final List<String> units;
  final num? usdRate;

  Future<void> _openContentKeypad(BuildContext context) async {
    final entered = await showDecimalKeypadSheet(
      context,
      initialValue: offer.content,
      title: context.l10n.packageContentLabel,
      suffix: offer.unit,
    );
    if (entered != null) onChanged(offer.copyWith(content: entered));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppStepper(
          label: l10n.packageCountLabel,
          hint: l10n.packageCountHint,
          value: offer.count,
          min: 1,
          compact: true,
          onChanged: (v) => onChanged(offer.copyWith(count: v)),
        ),
        verticalSpaceM,
        Text(l10n.packageContentLabel, style: context.text.heading),
        verticalSpaceS,
        Pressable(
          onTap: () => _openContentKeypad(context),
          effect: PressableEffect.sink,
          borderRadius: AppRadius.cardBorder,
          backgroundColor: colors.surface,
          borderColor: colors.outline,
          hasShadow: true,
          semanticLabel: l10n.packageContentLabel,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.keyHeight56,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.l16,
                vertical: AppSpacing.m12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      QuantityFormat.quantityWithUnit(
                        offer.content,
                        offer.unit,
                        locale: context.localeCode,
                      ),
                      style: context.text.title,
                    ),
                  ),
                  AppIcon(
                    Symbols.edit_rounded,
                    size: 20,
                    color: colors.onSurface,
                  ),
                ],
              ),
            ),
          ),
        ),
        verticalSpaceS,
        AppChipGroup<String>.single(
          options: [
            for (final unit in units) AppChipOption(value: unit, label: unit),
          ],
          selected: offer.unit,
          onChanged: (unit) => onChanged(offer.copyWith(unit: unit)),
        ),
        verticalSpaceM,
        AppAmountField(
          label: l10n.packageTotalLabel,
          helperText: l10n.packageTotalHint,
          value: offer.totalCup,
          usdRate: usdRate,
          onChanged: (v) => onChanged(offer.copyWith(totalCup: v)),
        ),
      ],
    );
  }
}
