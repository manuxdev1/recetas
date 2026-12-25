import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/bake_advice/bake_advice_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// «¿Qué horneo hoy?»: qué conviene hacer, por qué y si alcanzan los insumos.
class BakeAdviceView extends StackedView<BakeAdviceViewModel> {
  const BakeAdviceView({super.key});

  @override
  BakeAdviceViewModel viewModelBuilder(BuildContext context) =>
      getIt<BakeAdviceViewModel>();

  @override
  void onViewModelReady(BakeAdviceViewModel viewModel) => viewModel.load();

  @override
  Widget builder(
    BuildContext context,
    BakeAdviceViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(
              title: l10n.bakeAdviceTitle,
              onBack: viewModel.goBack,
            ),
            Expanded(
              child: AppDelayedLoader(
                isLoading: viewModel.isBusy && !viewModel.hasLoaded,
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
                  rowCount: 3,
                ),
                child: _AdviceBody(viewModel: viewModel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdviceBody extends StatelessWidget {
  const _AdviceBody({required this.viewModel});

  final BakeAdviceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final advice = viewModel.advice;

    return AppCroissantRefresh(
      onRefresh: viewModel.load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.l16,
          AppSpacing.s8,
          AppSpacing.l16,
          AppSpacing.xxl24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final item in advice.suggestions) ...[
            _AdviceCard(item: item, viewModel: viewModel),
            verticalSpaceM,
          ],
          if (advice.suggestions.isEmpty && advice.plannedCount > 0)
            AppEmptyState(
              icon: Symbols.event_note_rounded,
              title: l10n.bakeAdvicePlannedTitle,
              description: l10n.bakePlanEntry(advice.plannedCount),
              actionLabel: l10n.bakeAdviceOpenPlan,
              onAction: viewModel.openPlan,
            )
          else if (advice.suggestions.isEmpty)
            AppEmptyState(
              icon: advice.gap == null
                  ? Symbols.check_circle_rounded
                  : Symbols.edit_note_rounded,
              title: advice.gap == null
                  ? l10n.bakeAdviceNothingTitle
                  : l10n.bakeAdviceGapTitle,
              description: switch (advice.gap) {
                null => l10n.bakeAdviceNothingBody,
                BakeAdviceGap.recipes => l10n.bakeAdviceGapRecipes,
                BakeAdviceGap.sales => l10n.bakeAdviceGapSales,
                BakeAdviceGap.days => l10n.bakeAdviceGapDays,
              },
            ),
          if (advice.holds.isNotEmpty) ...[
            verticalSpaceS,
            Text(l10n.bakeAdviceHoldTitle, style: context.text.heading),
            verticalSpaceS,
            for (final hold in advice.holds) ...[
              _HoldCard(hold: hold),
              verticalSpaceS,
            ],
            if (advice.holds.any((h) => h is OldStockHold))
              Text(l10n.bakeAdviceHoldHint, style: context.text.help),
          ],
          verticalSpaceL,
          Text(l10n.bakeAdviceFootnote, style: context.text.help),
        ],
      ),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard({required this.item, required this.viewModel});

  final BakeAdviceItem item;
  final BakeAdviceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final version = item.version;
    final working = viewModel.isWorking;
    final bakeNow = item.bakeNow;

    final addButton = item.isReady
        ? AppButton.secondary(
            label: l10n.bakeAdviceAdd,
            icon: Symbols.add_rounded,
            expanded: true,
            onPressed: working
                ? null
                : () => warnIfFailed(context, viewModel.addToPlan(item)),
          )
        : AppButton.primary(
            label: l10n.bakeAdviceAdd,
            icon: Symbols.add_rounded,
            expanded: true,
            onPressed: working
                ? null
                : () => warnIfFailed(context, viewModel.addToPlan(item)),
          );
    void bake() => warnIfFailed(context, viewModel.bake(item));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            version == null
                ? item.productName
                : '${item.productName} · ${version.versionCode}',
            style: context.text.heading,
          ),
          if (version != null)
            Text(
              l10n.bakePlanItemAmount(
                batchesLabel(context, item.totalMultiplier),
                item.units,
                item.productName.toLowerCase(),
              ),
              style: context.text.body,
            ),
          for (final reason in item.reasons) ...[
            verticalSpaceS,
            _Line(
              icon: reason is OrdersReason
                  ? Symbols.assignment_rounded
                  : Symbols.trending_up_rounded,
              text: _reasonText(context, reason),
            ),
          ],
          if (version != null) ...[
            verticalSpaceS,
            _Line(
              icon: item.isReady
                  ? Symbols.check_circle_rounded
                  : Symbols.shopping_basket_rounded,
              text: _suppliesText(context, item),
            ),
            verticalSpaceS,
            _Profit(item: item),
          ],
          verticalSpaceM,
          if (version == null)
            AppButton.primary(
              label: l10n.bakePlanNoRecipe,
              icon: Symbols.menu_book_rounded,
              expanded: true,
              onPressed: () => viewModel.openProduct(item.productId),
            )
          else ...[
            if (item.isReady && bakeNow != null) ...[
              AppButton.primary(
                label: l10n.bakeAdviceBake(batchesLabel(context, bakeNow)),
                icon: Symbols.local_fire_department_rounded,
                expanded: true,
                onPressed: working ? null : bake,
              ),
              verticalSpaceS,
            ],
            addButton,
            if (!item.isReady && bakeNow != null) ...[
              verticalSpaceXs,
              AppButton.text(
                label: l10n.bakeAdviceBake(batchesLabel(context, bakeNow)),
                expanded: true,
                onPressed: working ? null : bake,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

String _reasonText(BuildContext context, BakeReason reason) {
  final l10n = context.l10n;
  return switch (reason) {
    OrdersReason(:final units, :final dueAt) => l10n.bakeAdviceOrders(
      units,
      relativeDayLabel(context, dueAt),
    ),
    SoldOutReason(
      :final soldUnits,
      :final days,
      :final expiredUnits,
      :final shelfLifeDays,
    ) =>
      expiredUnits == 0
          ? l10n.bakeAdviceSoldOut(soldUnits, days)
          : l10n.bakeAdviceSoldOutOld(
              soldUnits,
              days,
              expiredUnits,
              shelfLifeDays,
            ),
    RunningOutReason(
      :final soldUnits,
      :final days,
      :final unitsLeft,
      :final unitsComing,
      :final daysLeft,
    ) =>
      [
        daysLeft == 0 ? l10n.bakeAdviceEndsToday : l10n.bakeAdviceEndsTomorrow,
        if (unitsComing == 0)
          l10n.bakeAdviceLeft(unitsLeft)
        else
          l10n.bakeAdviceLeftComing(unitsLeft, unitsComing),
        l10n.bakeAdviceSold(soldUnits, days),
      ].join(' '),
  };
}

String _suppliesText(BuildContext context, BakeAdviceItem item) {
  final l10n = context.l10n;
  final shopping = item.shopping;
  if (item.isReady) {
    return item.leavesPlanShort
        ? l10n.bakeAdviceReadyPlanShort
        : l10n.bakeAdviceReady;
  }
  String names(Iterable<String> all) => all.join(', ');
  return [
    if (shopping.toBuy.isNotEmpty)
      l10n.bakeAdviceMissing(names(shopping.toBuy.map((s) => s.supplyName))),
    if (shopping.toReview.isNotEmpty)
      l10n.bakeAdviceReview(names(shopping.toReview.map((s) => s.supplyName))),
    if (shopping.supplies.isEmpty) l10n.bakeAdviceNoIngredients,
  ].join(' ');
}

/// Lo que deja una tanda, o por qué no se puede saber.
class _Profit extends StatelessWidget {
  const _Profit({required this.item});

  final BakeAdviceItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profit = item.profitCup;
    if (profit == null) {
      final unpriced = item.unpricedSupplies;
      return _Line(
        icon: Symbols.sell_rounded,
        text: !item.hasPrice
            ? l10n.bakeAdviceNoPrice
            : unpriced.isNotEmpty
            ? l10n.bakeAdviceUnpriced(unpriced.join(', '))
            : l10n.bakeAdviceUnknownCost,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.bakeAdvicePerBatch, style: context.text.body),
            MoneyPill(amountCup: profit),
          ],
        ),
        if (item.losesMoney) ...[
          verticalSpaceXs,
          _Line(icon: Symbols.warning_rounded, text: l10n.bakeAdviceLoses),
        ],
      ],
    );
  }
}

class _HoldCard extends StatelessWidget {
  const _HoldCard({required this.hold});

  final BakeHold hold;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(hold.productName, style: context.text.heading),
          Text(switch (hold) {
            OldStockHold(:final units, :final ageDays, :final shelfLifeDays) =>
              l10n.bakeAdviceOldStock(units, ageDays, shelfLifeDays),
            SlowSalesHold(:final soldUnits, :final days) => l10n.bakeAdviceSlow(
              soldUnits,
              days,
            ),
          }, style: context.text.body),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppIcon(icon, size: 20, color: context.colors.onSurfaceVariant),
      horizontalSpaceS,
      Expanded(child: Text(text, style: context.text.body)),
    ],
  );
}
