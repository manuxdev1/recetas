import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_button.dart';
import 'package:recetas/ui/widgets/app_card.dart';
import 'package:recetas/ui/widgets/app_checkbox.dart';
import 'package:recetas/ui/widgets/app_chip.dart';
import 'package:recetas/ui/widgets/app_dashed_button.dart';
import 'package:recetas/ui/widgets/app_text_field.dart';
import 'package:recetas/ui/widgets/package_price_sheet.dart';

/// Resultado devuelto al crear un nuevo insumo desde [showNewSupplySheet].
class NewSupplyInput {
  const NewSupplyInput({
    required this.name,
    required this.buyUnit,
    required this.initialPriceCup,
    this.package,
    this.toBuy = false,
  });

  final String name;
  final String buyUnit;
  final int initialPriceCup;

  /// Envases con los que se sacó el precio, para anotar la compra real en S53.
  final PackageOffer? package;

  /// Pidió anotarlo para comprar (solo se pregunta al revisar una receta).
  final bool toBuy;
}

/// Hoja modal compartida para crear rápidamente un insumo nuevo desde S53 o S50.
/// Con [forRecipe] llega con esos datos, el precio es opcional y pregunta si hay
/// que comprarlo. Con [initialPackage] llega con la unidad y el precio de esa
/// oferta.
Future<NewSupplyInput?> showNewSupplySheet(
  BuildContext context, {
  num? usdRate,
  ({String name, String buyUnit})? forRecipe,
  PackageOffer? initialPackage,
}) {
  final animations = context.animations;
  return showModalBottomSheet<NewSupplyInput>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.tokens.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: animations.sheetIn,
      reverseDuration: animations.sheetOut,
    ),
    builder: (sheetCtx) => _NewSupplySheetBody(
      usdRate: usdRate,
      forRecipe: forRecipe,
      initialPackage: initialPackage,
    ),
  );
}

class _NewSupplySheetBody extends HookWidget {
  const _NewSupplySheetBody({
    this.usdRate,
    this.forRecipe,
    this.initialPackage,
  });

  final num? usdRate;
  final ({String name, String buyUnit})? forRecipe;
  final PackageOffer? initialPackage;

  static const List<String> _units = UnitConverter.buyUnits;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;

    final recipe = forRecipe;
    final nameController = useTextEditingController(text: recipe?.name);
    final nameText = useValueListenable(nameController).text.trim();
    final selectedUnit = useState(
      recipe?.buyUnit ?? initialPackage?.storageUnit ?? 'lb',
    );
    final initialPrice = useState(
      initialPackage?.roundedPricePer(initialPackage!.storageUnit) ??
          (recipe == null ? 500 : 0),
    );
    final toBuy = useState(recipe != null);
    final package = useState<PackageOffer?>(initialPackage);

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.sheetBorder,
        border: Border(
          top: BorderSide(color: colors.outline, width: tokens.borderWidth),
          left: BorderSide(color: colors.outline, width: tokens.borderWidth),
          right: BorderSide(color: colors.outline, width: tokens.borderWidth),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl20,
        AppSpacing.m12,
        AppSpacing.xl20,
        bottomInset + bottomPad + AppSpacing.xl20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: AppRadius.pillBorder,
                ),
              ),
            ),
            verticalSpaceM,
            Text(l10n.supplyNewTitle, style: context.text.title),
            verticalSpaceM,
            AppTextField(
              controller: nameController,
              label: l10n.supplyNewNameLabel,
              hint: l10n.supplyNewNameHint,
              textInputAction: TextInputAction.done,
            ),
            verticalSpaceM,
            Text(l10n.supplyNewUnitLabel, style: context.text.heading),
            verticalSpaceS,
            AppChipGroup<String>.single(
              options: [
                for (final unit in _units)
                  AppChipOption(value: unit, label: unit),
              ],
              selected: selectedUnit.value,
              onChanged: (next) {
                // Un cambio a mano deja sin efecto la cuenta por envase.
                if (next != selectedUnit.value) package.value = null;
                selectedUnit.value = next;
              },
            ),
            verticalSpaceM,
            AppAmountField(
              label: l10n.supplyNewPriceLabel(selectedUnit.value),
              value: initialPrice.value,
              onChanged: (v) {
                if (v != initialPrice.value) package.value = null;
                initialPrice.value = v;
              },
              suffix: 'CUP',
              usdRate: usdRate,
              helperText: recipe == null
                  ? null
                  : l10n.supplyNewPriceOptionalHint,
              keypadTitle: l10n.supplyNewPriceLabel(selectedUnit.value),
            ),
            verticalSpaceM,
            AppDashedButton(
              label: l10n.packageCalcCta,
              icon: Symbols.calculate_rounded,
              onTap: () async {
                final offer = await showPackagePriceSheet(
                  context,
                  usdRate: usdRate,
                );
                if (offer == null || !context.mounted) return;
                selectedUnit.value = offer.storageUnit;
                initialPrice.value = offer.roundedPricePer(offer.storageUnit)!;
                package.value = offer;
              },
            ),
            if (recipe != null) ...[
              verticalSpaceM,
              Semantics(
                checked: toBuy.value,
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => toBuy.value = !toBuy.value,
                  child: Row(
                    children: [
                      AppCheckbox(checked: toBuy.value),
                      horizontalSpaceM,
                      Expanded(
                        child: Text(
                          l10n.supplyNewToBuy,
                          style: context.text.body,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            verticalSpaceXl,
            AppButton.primary(
              label: l10n.actionSave,
              icon: Symbols.check_rounded,
              expanded: true,
              onPressed:
                  (nameText.isNotEmpty &&
                      (recipe != null || initialPrice.value > 0))
                  ? () {
                      Navigator.of(context).pop(
                        NewSupplyInput(
                          name: nameText,
                          buyUnit: selectedUnit.value,
                          initialPriceCup: initialPrice.value,
                          package: package.value,
                          toBuy: toBuy.value,
                        ),
                      );
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
