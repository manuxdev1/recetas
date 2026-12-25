import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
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
                    isWinner: comparison?.winner == OfferWinner.a,
                    onChanged: viewModel.setOfferA,
                  ),
                  verticalSpaceL,
                  _OfferCard(
                    letter: 'B',
                    offer: viewModel.offerB,
                    unit: comparison?.unit,
                    price: comparison?.priceB,
                    isWinner: comparison?.winner == OfferWinner.b,
                    onChanged: viewModel.setOfferB,
                  ),
                ],
              ),
            ),
            // Fijo abajo para ver el resultado mientras se llenan las ofertas.
            StickyBottomBar(
              // Con letra grande no debe tapar las ofertas: se desliza por
              // dentro y deja a la vista el final, donde está el botón.
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                ),
                child: SingleChildScrollView(
                  reverse: true,
                  child: _ComparisonResult(
                    comparison: comparison,
                    areComparable: viewModel.areComparable,
                    onRecord: () => _record(context, viewModel),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Lleva la ganadora a «Compré» para el insumo que elija. Si no se sabe pasar
  /// la medida, se pregunta en vez de adivinar.
  Future<void> _record(
    BuildContext context,
    OfferCompareViewModel viewModel,
  ) async {
    final offer = viewModel.winningOffer;
    if (offer == null) return;
    final supplies = await viewModel.loadSupplies();
    if (!context.mounted) return;
    final choice = await showAppSheet<({Supply? supply})>(
      context,
      (_) => _SupplyChoiceSheet(supplies: supplies),
    );
    if (choice == null || !context.mounted) return;

    var supply = choice.supply;
    if (supply == null) {
      final created = await showNewSupplySheet(context, initialPackage: offer);
      if (created == null) return;
      supply = await viewModel.createSupply(
        name: created.name,
        buyUnit: created.buyUnit,
        initialPriceCup: created.initialPriceCup,
      );
    }

    var quantity = await viewModel.quantityFor(supply, offer);
    if (quantity == null) {
      if (!context.mounted) return;
      quantity = await showDecimalKeypadSheet(
        context,
        initialValue: 0,
        title: context.l10n.offerCompareAskQuantity(
          supply.name,
          supply.buyUnit,
        ),
        suffix: supply.buyUnit,
      );
      if (quantity == null || quantity <= 0) return;
    }
    viewModel.openPurchase(
      supply: supply,
      quantity: quantity,
      totalCup: offer.totalCup,
    );
  }

  @override
  OfferCompareViewModel viewModelBuilder(BuildContext context) =>
      getIt<OfferCompareViewModel>();
}

/// Pregunta para qué insumo es la oferta. Devuelve un registro sin insumo si es
/// uno nuevo.
class _SupplyChoiceSheet extends StatelessWidget {
  const _SupplyChoiceSheet({required this.supplies});

  final List<Supply> supplies;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.purchaseWhatLabel, style: context.text.title),
        verticalSpaceM,
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final supply in supplies)
              AppChip(
                label: supply.name,
                selected: false,
                onTap: () => Navigator.of(context).pop((supply: supply)),
              ),
          ],
        ),
        verticalSpaceM,
        AppDashedButton(
          label: l10n.suppliesAddNew,
          icon: Symbols.add_rounded,
          onTap: () => Navigator.of(context).pop((supply: null)),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.letter,
    required this.offer,
    required this.unit,
    required this.price,
    required this.isWinner,
    required this.onChanged,
  });

  final String letter;
  final PackageOffer offer;
  final String? unit;
  final double? price;
  final bool isWinner;
  final ValueChanged<PackageOffer> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeCode;
    // Sin comparación todavía, cada oferta muestra su propio precio.
    final shownUnit = unit ?? offer.storageUnit;
    final shownPrice = price ?? offer.pricePer(shownUnit);

    return AppCard(
      padding: EdgeInsets.zero,
      elevated: isWinner,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OfferCardHeader(letter: letter, isWinner: isWinner),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.l16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
          ),
        ],
      ),
    );
  }
}

/// Cabecera de la oferta: color mantequilla y sello solo en la ganadora.
class _OfferCardHeader extends StatelessWidget {
  const _OfferCardHeader({required this.letter, required this.isWinner});

  final String letter;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final animations = context.animations;

    return AnimatedContainer(
      duration: animations.quick,
      curve: animations.quickCurve,
      constraints: const BoxConstraints(minHeight: AppSpacing.keyHeight56),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.l16,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: isWinner ? colors.primary : colors.surface,
        // Radio interior: el de la tarjeta menos su borde.
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card - tokens.borderWidth),
        ),
        border: Border(
          bottom: BorderSide(color: colors.outline, width: tokens.borderWidth),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.offerCompareName(letter),
              style: context.text.title.copyWith(
                color: isWinner ? colors.onPrimary : colors.onSurface,
              ),
            ),
          ),
          horizontalSpaceS,
          BounceIn(
            visible: isWinner,
            rotationTurnsWhenHidden: -0.05,
            child: isWinner ? const _WinnerStamp() : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _WinnerStamp extends StatelessWidget {
  const _WinnerStamp();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tokens.successContainer,
        borderRadius: AppRadius.pillBorder,
        border: Border.all(
          color: context.colors.outline,
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            Symbols.check_circle_rounded,
            size: 18,
            color: tokens.onSuccessContainer,
          ),
          horizontalSpaceXs,
          Text(
            context.l10n.offerCompareStamp,
            style: AppTextStyles.style(
              size: 14,
              weight: FontWeight.w800,
              color: tokens.onSuccessContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonResult extends StatelessWidget {
  const _ComparisonResult({
    required this.comparison,
    required this.areComparable,
    required this.onRecord,
  });

  final OfferComparison? comparison;
  final bool areComparable;
  final VoidCallback onRecord;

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
          if (result != null) ...[
            // Cara a cara siempre visible: las tarjetas no entran juntas.
            Row(
              children: [
                Expanded(
                  child: _DuelTile(
                    letter: 'A',
                    price: result.priceA,
                    unit: result.unit,
                    isWinner: result.winner == OfferWinner.a,
                  ),
                ),
                horizontalSpaceM,
                Expanded(
                  child: _DuelTile(
                    letter: 'B',
                    price: result.priceB,
                    unit: result.unit,
                    isWinner: result.winner == OfferWinner.b,
                  ),
                ),
              ],
            ),
            verticalSpaceM,
          ],
          Text(
            title,
            style: result == null ? context.text.body : context.text.title,
          ),
          if (detail != null) ...[
            Text(detail, style: context.text.body),
            verticalSpaceM,
            AppButton.primary(
              label: l10n.offerCompareRecordCta,
              icon: Symbols.shopping_basket_rounded,
              expanded: true,
              onPressed: onRecord,
            ),
          ],
        ],
      ),
    );
  }
}

/// Precio por unidad de una oferta en el cara a cara; la ganadora se destaca
/// con color, sombra e ícono (nunca solo con color).
class _DuelTile extends StatelessWidget {
  const _DuelTile({
    required this.letter,
    required this.price,
    required this.unit,
    required this.isWinner,
  });

  final String letter;
  final double price;
  final String unit;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final animations = context.animations;
    final foreground = isWinner ? colors.onPrimary : colors.onSurface;

    return AnimatedContainer(
      duration: animations.quick,
      curve: animations.quickCurve,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m12,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: isWinner ? colors.primary : colors.surface,
        borderRadius: AppRadius.cardBorder,
        border: Border.all(color: colors.outline, width: tokens.borderWidth),
        boxShadow: isWinner ? [tokens.hardShadow] : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.offerCompareName(letter),
                  style: AppTextStyles.style(
                    size: 14,
                    weight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
              if (isWinner)
                AppIcon(
                  Symbols.check_circle_rounded,
                  size: 20,
                  color: foreground,
                ),
            ],
          ),
          // Achica el número antes que cortarlo en pantallas angostas.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              QuantityFormat.unitPrice(price, locale: context.localeCode),
              style: AppTextStyles.style(
                size: 28,
                weight: FontWeight.w800,
                height: 1.1,
                color: foreground,
                tabular: true,
              ),
            ),
          ),
          Text(
            l10n.purchaseCupPerUnit(unit),
            style: AppTextStyles.style(
              size: 13,
              weight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
