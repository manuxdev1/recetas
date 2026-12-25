import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_button.dart';
import 'package:recetas/ui/widgets/package_offer_fields.dart';

/// Hoja que saca el precio por unidad a partir de los envases comprados.
///
/// Con [buyUnit] el precio se calcula en esa unidad y solo se ofrecen las
/// convertibles a ella; sin [buyUnit] (insumo nuevo) se usa
/// [PackageOffer.storageUnit]. Devuelve `null` si se cierra sin aplicar.
Future<PackageOffer?> showPackagePriceSheet(
  BuildContext context, {
  String? buyUnit,
  Map<String, double> customConversions = const {},
  num? usdRate,
}) {
  final animations = context.animations;
  return showModalBottomSheet<PackageOffer>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.tokens.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: animations.sheetIn,
      reverseDuration: animations.sheetOut,
    ),
    builder: (_) => _PackagePriceSheetBody(
      buyUnit: buyUnit,
      customConversions: customConversions,
      usdRate: usdRate,
    ),
  );
}

class _PackagePriceSheetBody extends HookWidget {
  const _PackagePriceSheetBody({
    this.buyUnit,
    required this.customConversions,
    this.usdRate,
  });

  final String? buyUnit;
  final Map<String, double> customConversions;
  final num? usdRate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final locale = context.localeCode;

    final units = buyUnit == null
        ? PackageOffer.units
        : PackageOffer.unitsFor(buyUnit!, customConversions);
    final offerState = useState(PackageOffer(unit: units.first));
    final offer = offerState.value;

    final target = buyUnit ?? offer.storageUnit;
    final price = offer.pricePer(target, customConversions);
    final rounded = offer.roundedPricePer(target, customConversions) ?? 0;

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
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl20,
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
            Text(l10n.packageCalcTitle, style: context.text.title),
            verticalSpaceM,
            PackageOfferFields(
              offer: offer,
              onChanged: (next) => offerState.value = next,
              units: units,
              usdRate: usdRate,
            ),
            verticalSpaceL,
            Container(
              padding: const EdgeInsets.all(AppSpacing.l16),
              decoration: BoxDecoration(
                color: tokens.successContainer,
                borderRadius: AppRadius.cardBorder,
                border: Border.all(
                  color: colors.outline,
                  width: tokens.borderWidth,
                ),
              ),
              child: price == null
                  ? Text(
                      l10n.packageResultEmpty,
                      style: context.text.body.copyWith(
                        color: tokens.onSuccessContainer,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.packageResultPrice(
                            QuantityFormat.unitPrice(price, locale: locale),
                            target,
                          ),
                          style: context.text.heading.copyWith(
                            color: tokens.onSuccessContainer,
                          ),
                        ),
                        Text(
                          l10n.packageResultContent(
                            QuantityFormat.decimal(
                              offer.quantityIn(target, customConversions)!,
                              locale: locale,
                            ),
                            target,
                          ),
                          style: context.text.help.copyWith(
                            color: tokens.onSuccessContainer,
                          ),
                        ),
                      ],
                    ),
            ),
            if (offer.losesPrecisionIn(target, customConversions)) ...[
              verticalSpaceS,
              Text(
                l10n.packageRoundingWarning(
                  MoneyFormat.groupInt(rounded, locale: locale),
                  target,
                ),
                style: context.text.help.copyWith(color: colors.error),
              ),
            ],
            verticalSpaceL,
            AppButton.primary(
              label: l10n.packageApplyCta,
              icon: Symbols.check_rounded,
              expanded: true,
              onPressed: rounded > 0
                  ? () => Navigator.of(context).pop(offer)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
