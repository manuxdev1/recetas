import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/screen/offer_compare/offer_compare_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Comparador de dos ofertas por envases según el precio de la misma unidad.
class OfferCompareView extends StackedView<OfferCompareViewModel> {
  const OfferCompareView({super.key});

  @override
  Widget builder(
    BuildContext context,
    OfferCompareViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;
    final comparison = viewModel.comparison;

    return Scaffold(
      backgroundColor: context.tokens.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(
              title: l10n.offerCompareTitle,
              onBack: viewModel.close,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.l16,
                  0,
                  AppSpacing.l16,
                  AppSpacing.xxl24,
                ),
                children: [
                  _OfferCard(
                    letter: 'A',
                    offer: viewModel.offerA,
                    unit: comparison?.unit,
                    price: comparison?.priceA,
                    onChanged: viewModel.setOfferA,
                  ),
                  verticalSpaceL,
                  _OfferCard(
                    letter: 'B',
                    offer: viewModel.offerB,
                    unit: comparison?.unit,
                    price: comparison?.priceB,
                    onChanged: viewModel.setOfferB,
                  ),
                ],
              ),
            ),
            // Fijo abajo para ver el resultado mientras se llenan las ofertas.
            StickyBottomBar(
              child: _ComparisonResult(
                comparison: comparison,
                areComparable: viewModel.areComparable,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  OfferCompareViewModel viewModelBuilder(BuildContext context) =>
      getIt<OfferCompareViewModel>();
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.letter,
    required this.offer,
    required this.unit,
    required this.price,
    required this.onChanged,
  });

  final String letter;
  final PackageOffer offer;
  final String? unit;
  final double? price;
  final ValueChanged<PackageOffer> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeCode;
    // Sin comparación todavía, cada oferta muestra su propio precio.
    final shownUnit = unit ?? offer.storageUnit;
    final shownPrice = price ?? offer.pricePer(shownUnit);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.l16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.offerCompareName(letter), style: context.text.title),
          verticalSpaceM,
          PackageOfferFields(
            offer: offer,
            onChanged: onChanged,
            units: PackageOffer.units,
          ),
          if (shownPrice != null) ...[
            verticalSpaceM,
            Text(
              l10n.packageResultPrice(
                QuantityFormat.unitPrice(shownPrice, locale: locale),
                shownUnit,
              ),
              style: context.text.heading,
            ),
            Text(
              l10n.packageResultContent(
                QuantityFormat.decimal(
                  offer.quantityIn(shownUnit)!,
                  locale: locale,
                ),
                shownUnit,
              ),
              style: context.text.help,
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparisonResult extends StatelessWidget {
  const _ComparisonResult({
    required this.comparison,
    required this.areComparable,
  });

  final OfferComparison? comparison;
  final bool areComparable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = comparison;

    final String title;
    String? detail;
    if (!areComparable) {
      title = l10n.offerCompareIncompatible;
    } else if (result == null) {
      title = l10n.offerCompareEmpty;
    } else if (result.winner == OfferWinner.tie) {
      title = l10n.offerCompareTie;
    } else {
      title = l10n.offerCompareWinner(
        result.winner == OfferWinner.a ? 'A' : 'B',
      );
      detail = l10n.offerCompareCheaper(result.unit, result.percentCheaper);
    }

    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: result == null ? context.text.body : context.text.title,
          ),
          if (detail != null) Text(detail, style: context.text.body),
        ],
      ),
    );
  }
}
