import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/screen/shopping_list/shopping_list_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// S54: Lista "Para comprar" con insumos por debajo del mínimo o lo exacto que
/// falta para «Voy a hornear», casillas
/// de selección estilo Papel de panadería, estimado en CUP y anotado en serie en S53.
class ShoppingListView extends StackedView<ShoppingListViewModel> {
  const ShoppingListView({super.key, this.forPlan = false});

  /// Abre con lo que falta para «Voy a hornear» en vez de lo del mínimo.
  final bool forPlan;

  @override
  void onViewModelReady(ShoppingListViewModel viewModel) {
    viewModel.init(forPlan: forPlan);
  }

  @override
  Widget builder(
    BuildContext context,
    ShoppingListViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final locale = context.localeCode;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(
              title: l10n.shoppingListTitle,
              subtitle: viewModel.showsPlan
                  ? l10n.shoppingListPlanSubtitle
                  : l10n.shoppingListSubtitle,
              onBack: viewModel.goBack,
              trailing:
                  viewModel.items.isNotEmpty || viewModel.toReview.isNotEmpty
                  ? AppIconButton(
                      icon: Symbols.share_rounded,
                      semanticLabel: l10n.shoppingListShareTooltip,
                      onPressed: () => _copyList(context, viewModel),
                    )
                  : null,
            ),
            Expanded(
              child: AppDelayedLoader(
                isLoading:
                    viewModel.busy('shopping_list_load') &&
                    !viewModel.hasLoaded,
                hasData: viewModel.hasLoaded && !viewModel.hasError,
                errorTitle: viewModel.hasError
                    ? l10n.loadingLoadErrorTitle
                    : null,
                errorBody: viewModel.hasError
                    ? l10n.loadingLoadErrorBody
                    : null,
                onRetry: viewModel.load,
                skeleton: const AppScreenSkeleton(
                  showHeroCard: false,
                  rowCount: 4,
                ),
                child: AppCroissantRefresh(
                  onRefresh: viewModel.load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.l16,
                      AppSpacing.s8,
                      AppSpacing.l16,
                      AppSpacing.xxl24,
                    ),
                    children: [
                      if (viewModel.plannedCount > 0) ...[
                        AppSegmentedControl<bool>(
                          expanded: true,
                          options: [
                            AppChipOption(
                              value: false,
                              label: l10n.shoppingListByMinimum,
                            ),
                            AppChipOption(
                              value: true,
                              label: l10n.shoppingListForPlan,
                            ),
                          ],
                          selected: viewModel.showsPlan,
                          onChanged: viewModel.showPlan,
                        ),
                        verticalSpaceM,
                      ],
                      if (viewModel.items.isEmpty && viewModel.toReview.isEmpty)
                        AppEmptyState(
                          icon: Symbols.check_circle_rounded,
                          badgeColor: tokens.successContainer,
                          badgeForegroundColor: tokens.onSuccessContainer,
                          title: viewModel.showsPlan
                              ? l10n.bakePlanReady
                              : l10n.shoppingListEmptyTitle,
                          description: viewModel.showsPlan
                              ? l10n.shoppingListPlanEmptyBody
                              : l10n.shoppingListEmptyBody,
                        ),
                      for (var i = 0; i < viewModel.items.length; i++) ...[
                        if (i > 0) verticalSpace(10),
                        _ShoppingRowCard(
                          item: viewModel.items[i],
                          cheapest: viewModel.cheapestPlaceOf(
                            viewModel.items[i].supplyId,
                          ),
                          selected: viewModel.isSelected(
                            viewModel.items[i].supplyId,
                          ),
                          locale: locale,
                          onTap: () =>
                              viewModel.toggleItem(viewModel.items[i].supplyId),
                        ),
                      ],
                      for (final item in viewModel.toReview) ...[
                        verticalSpace(10),
                        _ReviewCard(
                          item: item,
                          onTap: () => viewModel.editSupply(item.supplyId),
                        ),
                      ],
                      if (viewModel.covered.isNotEmpty) ...[
                        verticalSpaceL,
                        _CoveredCard(items: viewModel.covered),
                      ],
                      // El consejo habla de la cantidad sugerida.
                      if (!viewModel.showsPlan &&
                          viewModel.items.isNotEmpty) ...[
                        verticalSpace(10),
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppIcon(
                                Symbols.lightbulb_rounded,
                                size: 22,
                                color: colors.onSurface,
                              ),
                              horizontalSpace(10),
                              Expanded(
                                child: Text(
                                  l10n.shoppingListTipBody,
                                  style: AppTextStyles.style(
                                    size: 13,
                                    weight: FontWeight.w400,
                                    height: 1.4,
                                    color: colors.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!viewModel.openedFromPlan) ...[
                        verticalSpaceM,
                        AppNavCard(
                          icon: Symbols.event_note_rounded,
                          title: l10n.bakePlanTitle,
                          help: l10n.bakePlanEntry(viewModel.plannedCount),
                          onTap: viewModel.openPlan,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (viewModel.items.isNotEmpty)
              StickyBottomBar(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            viewModel.selectedCount > 0
                                ? l10n.shoppingListCheckedOfTotal(
                                    viewModel.selectedCount,
                                    viewModel.items.length,
                                  )
                                : l10n.shoppingListItemsCount(
                                    viewModel.items.length,
                                  ),
                            style: AppTextStyles.style(
                              size: 15,
                              weight: FontWeight.w700,
                              color: colors.onSurface,
                              tabular: true,
                            ),
                          ),
                        ),
                        // Sin ningún precio no hay total que decir.
                        if (viewModel.selectedEstimatedCostCup > 0)
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '≈ ${MoneyFormat.groupInt(viewModel.selectedEstimatedCostCup, locale: locale)}',
                                  style: AppTextStyles.style(
                                    size: 24,
                                    weight: FontWeight.w800,
                                    color: colors.onSurface,
                                    tabular: true,
                                  ),
                                ),
                                TextSpan(
                                  text: ' CUP',
                                  style: AppTextStyles.style(
                                    size: 13,
                                    weight: FontWeight.w800,
                                    color: colors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (viewModel.unpricedCount > 0) ...[
                      verticalSpaceXs,
                      Text(
                        l10n.shoppingListUnpricedNote(viewModel.unpricedCount),
                        style: context.text.help,
                      ),
                    ],
                    verticalSpace(10),
                    AppButton.primary(
                      label: l10n.shoppingListSelectedCount(
                        viewModel.selectedCount,
                      ),
                      icon: Symbols.shopping_basket_rounded,
                      expanded: true,
                      onPressed: viewModel.selectedCount > 0
                          ? viewModel.startBuyingSelected
                          : null,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyList(
    BuildContext context,
    ShoppingListViewModel viewModel,
  ) async {
    final l10n = context.l10n;
    final text = viewModel.buildShareText(
      header: l10n.shoppingListShareHeader,
      review: l10n.shoppingListReview,
      locale: context.localeCode,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.shoppingListCopiedSnack)));
  }

  @override
  ShoppingListViewModel viewModelBuilder(BuildContext context) =>
      getIt<ShoppingListViewModel>();
}

class _ShoppingRowCard extends StatelessWidget {
  const _ShoppingRowCard({
    required this.item,
    required this.cheapest,
    required this.selected,
    required this.locale,
    required this.onTap,
  });

  final ShoppingListItem item;
  final PlacePrice? cheapest;
  final bool selected;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final needed = item.neededQty;

    final currentStr = QuantityFormat.decimal(
      item.currentStock,
      locale: locale,
    );
    final minStr = QuantityFormat.decimal(item.minStock, locale: locale);
    final buyStr = QuantityFormat.decimal(item.suggestedBuyQty, locale: locale);
    final unitPriceStr = MoneyFormat.groupInt(
      item.unitPriceCup,
      locale: locale,
    );
    final unitPriceLabel = item.buyUnit == 'u'
        ? l10n.shoppingListUnitPriceEach(unitPriceStr)
        : l10n.shoppingListUnitPriceAt(unitPriceStr, item.buyUnit);

    return Semantics(
      button: true,
      checked: selected,
      child: Pressable(
        onTap: onTap,
        effect: PressableEffect.sink,
        hasShadow: !selected,
        shadowOffset: selected ? Offset.zero : AppShadows.hardOffset,
        borderRadius: AppRadius.cardBorder,
        backgroundColor: selected ? colors.surfaceContainerLow : colors.surface,
        borderColor: colors.outline,
        semanticButton: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              AppCheckbox(checked: selected),
              horizontalSpaceM,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: item.supplyName,
                            style: AppTextStyles.style(
                              size: 16,
                              weight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          TextSpan(
                            text: ' · $buyStr ${item.buyUnit}',
                            style: AppTextStyles.style(
                              size: 16,
                              weight: FontWeight.w800,
                              color: colors.onSurface,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    verticalSpace(2),
                    Text(
                      needed == null
                          ? l10n.shoppingListNeedLine(
                              currentStr,
                              item.buyUnit,
                              minStr,
                            )
                          : l10n.shoppingListPlanLine(
                              QuantityFormat.decimal(needed, locale: locale),
                              item.buyUnit,
                              currentStr,
                            ),
                      style: AppTextStyles.style(
                        size: 12,
                        weight: FontWeight.w400,
                        color: colors.onSurfaceVariant,
                        tabular: true,
                      ),
                    ),
                    if (cheapest case final best?)
                      Text(
                        l10n.shoppingListCheapest(
                          best.place,
                          l10n.purchaseAge(best.daysAgo),
                        ),
                        style: AppTextStyles.style(
                          size: 12,
                          weight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                  ],
                ),
              ),
              horizontalSpaceM,
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.unitPriceCup <= 0
                        ? l10n.prodEditNoPrice
                        : '≈ ${MoneyFormat.groupInt(item.estimatedCostCup, locale: locale)}',
                    style: AppTextStyles.style(
                      size: 15,
                      weight: FontWeight.w800,
                      color: colors.onSurface,
                      tabular: true,
                    ),
                  ),
                  if (item.unitPriceCup > 0)
                    Text(
                      unitPriceLabel,
                      style: AppTextStyles.style(
                        size: 11,
                        weight: FontWeight.w400,
                        color: colors.onSurfaceVariant,
                        tabular: true,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un insumo del plan que la receta pide en una medida que no se sabe pasar a
/// la de compra.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.item, required this.onTap});

  final ShoppingListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final amounts = [
      for (final MapEntry(key: unit, value: quantity)
          in item.recipeAmounts.entries)
        '${QuantityFormat.decimal(quantity, locale: context.localeCode)} $unit',
    ].join(' + ');
    return AppNavCard(
      icon: Symbols.straighten_rounded,
      title: '${item.supplyName} · ${l10n.shoppingListReview}',
      help: l10n.shoppingListReviewBody(amounts, item.buyUnit),
      onTap: onTap,
      backgroundColor: colors.secondaryContainer,
    );
  }
}

/// Lo del plan que ya alcanza con lo que hay en casa.
class _CoveredCard extends StatelessWidget {
  const _CoveredCard({required this.items});

  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeCode;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.shoppingListCovered, style: context.text.heading),
          for (final item in items) ...[
            verticalSpaceS,
            Text(item.supplyName, style: context.text.body),
            Text(
              l10n.shoppingListPlanLine(
                QuantityFormat.decimal(item.neededQty ?? 0, locale: locale),
                item.buyUnit,
                QuantityFormat.decimal(item.currentStock, locale: locale),
              ),
              style: context.text.help,
            ),
          ],
        ],
      ),
    );
  }
}
