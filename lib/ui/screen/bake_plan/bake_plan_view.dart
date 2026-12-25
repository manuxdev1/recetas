import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/batch/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/bake_plan/bake_plan_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// «Voy a hornear»: lo que va a hacer en los próximos días y lo que le falta
/// comprar para hacerlo.
class BakePlanView extends StackedView<BakePlanViewModel> {
  const BakePlanView({super.key});

  @override
  BakePlanViewModel viewModelBuilder(BuildContext context) =>
      getIt<BakePlanViewModel>();

  @override
  void onViewModelReady(BakePlanViewModel viewModel) => viewModel.load();

  @override
  Widget builder(
    BuildContext context,
    BakePlanViewModel viewModel,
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
              title: l10n.bakePlanTitle,
              subtitle: l10n.bakePlanSubtitle,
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
                child: _PlanBody(viewModel: viewModel),
              ),
            ),
            if (viewModel.items.isNotEmpty && !viewModel.hasError)
              _ShoppingBar(viewModel: viewModel),
          ],
        ),
      ),
    );
  }
}

/// «½ tanda», «1 tanda», «2½ tandas».
String _batchesLabel(BuildContext context, double multiplier) {
  final whole = multiplier.floor();
  final half = multiplier > whole ? '½' : '';
  return context.l10n.bakePlanBatches(
    multiplier <= 1 ? 1 : 2,
    '${whole == 0 ? '' : whole}$half',
  );
}

class _PlanBody extends StatelessWidget {
  const _PlanBody({required this.viewModel});

  final BakePlanViewModel viewModel;

  Future<void> _try(BuildContext context, Future<bool> action) async {
    final message = context.l10n.orderActionError;
    final messenger = ScaffoldMessenger.of(context);
    if (await action) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openItem(BuildContext context, {BakePlanItem? item}) async {
    await _try(context, viewModel.loadOptions());
    final options = viewModel.options;
    if (options == null || !context.mounted) return;
    final result = await showAppSheet<_ItemResult>(
      context,
      (_) => _ItemSheet(options: options, item: item),
    );
    if (result == null || !context.mounted) return;
    switch (result) {
      case (:final draft?) when item == null:
        await _try(context, viewModel.add([draft]));
      case (:final draft?):
        await _try(context, viewModel.update(item!, draft));
      case _:
        final removed = await viewModel.remove(item!);
        if (!context.mounted) return;
        if (!removed) return _try(context, Future.value(false));
        showUndoSnack(
          context,
          message: context.l10n.bakePlanRemoved(item.productName),
          onUndo: () => viewModel.add([item.toDraft()]),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final working = viewModel.isWorking;

    return AppCroissantRefresh(
      onRefresh: viewModel.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.l16,
          AppSpacing.s8,
          AppSpacing.l16,
          AppSpacing.xxl24,
        ),
        children: [
          for (final suggestion in viewModel.suggestions) ...[
            _SuggestionCard(
              suggestion: suggestion,
              onAdd: working
                  ? null
                  : () => _try(context, viewModel.add(suggestion.toDrafts())),
              onOpenProduct: () => viewModel.openProduct(suggestion.productId),
            ),
            verticalSpaceM,
          ],
          for (final item in viewModel.items) ...[
            _ItemCard(
              item: item,
              onEdit: () => _openItem(context, item: item),
              onBake: working
                  ? null
                  : () => _try(context, viewModel.bake(item)),
              onRecord: working
                  ? null
                  : () => _try(context, viewModel.recordBatch(item)),
            ),
            verticalSpaceM,
          ],
          if (viewModel.items.isEmpty)
            AppEmptyState(
              icon: Symbols.event_note_rounded,
              title: l10n.bakePlanEmptyTitle,
              description: l10n.bakePlanEmptyBody,
              actionLabel: l10n.bakePlanAdd,
              actionIcon: Symbols.add_rounded,
              onAction: () => _openItem(context),
            )
          else
            AppDashedButton(
              label: l10n.bakePlanAdd,
              onTap: () => _openItem(context),
            ),
        ],
      ),
    );
  }
}

/// Lo que falta para los encargos y el plan todavía no cubre.
class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.onAdd,
    required this.onOpenProduct,
  });

  final BakeSuggestion suggestion;
  final VoidCallback? onAdd;
  final VoidCallback onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final hasRecipe = suggestion.versionId != null;
    final batches = _batchesLabel(context, suggestion.totalMultiplier);
    final fg = colors.onSecondaryContainer;

    return AppCard(
      backgroundColor: colors.secondaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.bakePlanMissing(
              suggestion.missingUnits,
              suggestion.productName.toLowerCase(),
            ),
            style: context.text.heading.copyWith(color: fg),
          ),
          Text(
            l10n.bakePlanMissingFor(
              relativeDayLabel(context, suggestion.dueAt),
            ),
            style: context.text.body.copyWith(color: fg),
          ),
          verticalSpaceS,
          AppButton.secondary(
            label: hasRecipe
                ? l10n.bakePlanAddBatches(batches, suggestion.units)
                : l10n.bakePlanNoRecipe,
            icon: hasRecipe ? Symbols.add_rounded : Symbols.menu_book_rounded,
            expanded: true,
            onPressed: hasRecipe ? onAdd : onOpenProduct,
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.onEdit,
    required this.onBake,
    required this.onRecord,
  });

  final BakePlanItem item;
  final VoidCallback onEdit;
  final VoidCallback? onBake;
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final day = item.day;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.productName} · ${item.versionCode}',
                      style: context.text.heading,
                    ),
                    Text(
                      l10n.bakePlanItemAmount(
                        _batchesLabel(context, item.multiplier),
                        item.units,
                        item.productName.toLowerCase(),
                      ),
                      style: context.text.body,
                    ),
                    if (day != null)
                      Text(
                        relativeDayLabel(context, day),
                        style: context.text.help,
                      ),
                  ],
                ),
              ),
              horizontalSpaceS,
              AppIconButton(
                icon: Symbols.edit_rounded,
                semanticLabel: l10n.bakePlanEdit(item.productName),
                onPressed: onEdit,
              ),
            ],
          ),
          verticalSpaceS,
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              AppButton.primary(
                label: l10n.actionBake,
                icon: Symbols.local_fire_department_rounded,
                compact: true,
                onPressed: onBake,
              ),
              AppButton.text(
                label: l10n.recordBatchCta,
                compact: true,
                onPressed: onRecord,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lo que decidió en la hoja; sin `draft`, quitarlo del plan.
typedef _ItemResult = ({BakePlanItemDraft? draft});

/// Agregar algo al plan o cambiarlo: qué, cuánto y para cuándo.
class _ItemSheet extends HookWidget {
  const _ItemSheet({required this.options, this.item});

  final List<VersionPricingOption> options;
  final BakePlanItem? item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = this.item;
    final products = {for (final o in options) o.productId: o.productName};
    // Con un solo producto no hay nada que elegir.
    final productId = useState(
      item?.productId ?? (products.length == 1 ? products.keys.first : null),
    );
    final versionId = useState(item?.versionId);
    final multiplier = useState(item?.multiplier ?? 1.0);
    final day = useState(item?.day);

    final versions = options
        .where((o) => o.productId == productId.value)
        .toList();
    // La primera es la mejor o, si no hay, la más reciente.
    final version =
        versions.where((v) => v.versionId == versionId.value).firstOrNull ??
        versions.firstOrNull;

    if (options.isEmpty) {
      return AppEmptyState(
        icon: Symbols.menu_book_rounded,
        title: l10n.bakeSelectEmptyTitle,
        description: l10n.bakeSelectEmptyBody,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          item?.productName ?? l10n.bakeSelectTitle,
          style: context.text.title,
        ),
        if (item == null) ...[
          verticalSpaceM,
          AppChipGroup<String>.single(
            options: [
              for (final MapEntry(:key, :value) in products.entries)
                AppChipOption(value: key, label: value),
            ],
            selected: productId.value,
            showCheckWhenSelected: true,
            onChanged: (next) {
              productId.value = next;
              versionId.value = null;
            },
          ),
        ],
        if (version != null) ...[
          if (versions.length > 1) ...[
            verticalSpaceL,
            Text(l10n.bakePlanVersion, style: context.text.heading),
            verticalSpaceS,
            AppChipGroup<String>.single(
              options: [
                for (final v in versions)
                  AppChipOption(
                    value: v.versionId,
                    label: '${v.versionCode} · ${v.versionTitle}',
                  ),
              ],
              selected: version.versionId,
              onChanged: (next) => versionId.value = next,
            ),
          ],
          verticalSpaceL,
          Text(l10n.bakePlanHowMuch, style: context.text.heading),
          verticalSpaceS,
          BatchSizePills(
            baseYield: version.expectedYield,
            selected: multiplier.value,
            onChanged: (next) => multiplier.value = next,
          ),
          verticalSpaceXs,
          Text(l10n.bakePlanMoreHint, style: context.text.help),
          verticalSpaceL,
          Text(l10n.bakePlanWhen, style: context.text.heading),
          verticalSpaceS,
          DayChips(
            day: day.value,
            // Tocar el mismo día lo quita: es opcional.
            onChanged: (next) => day.value = next == day.value ? null : next,
          ),
        ],
        verticalSpaceXl,
        AppButton.primary(
          label: item == null ? l10n.bakePlanAddCta : l10n.actionSave,
          expanded: true,
          onPressed: version == null
              ? null
              : () => Navigator.of(context).pop((
                  draft: BakePlanItemDraft(
                    versionId: version.versionId,
                    multiplier: multiplier.value,
                    day: day.value,
                  ),
                )),
        ),
        if (item != null) ...[
          verticalSpaceS,
          AppButton.text(
            label: l10n.bakePlanRemove,
            expanded: true,
            onPressed: () => Navigator.of(context).pop((draft: null)),
          ),
        ],
      ],
    );
  }
}

/// Qué falta comprar para todo el plan y cuánto cuesta.
class _ShoppingBar extends StatelessWidget {
  const _ShoppingBar({required this.viewModel});

  final BakePlanViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shopping = viewModel.shopping;
    final missing = shopping.toBuy.length;
    final review = shopping.toReview.length;

    return StickyBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (missing > 0)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.s8,
              children: [
                Text(l10n.bakePlanToBuy(missing), style: context.text.heading),
                // Sin ningún precio no hay total que decir.
                if (shopping.costCup > 0)
                  Text(
                    '≈ ${MoneyFormat.cup(shopping.costCup, locale: context.localeCode)}',
                    style: context.text.heading,
                  ),
              ],
            )
          else if (shopping.isReady)
            Text(l10n.bakePlanReady, style: context.text.heading),
          if (shopping.unpricedCount > 0)
            Text(
              l10n.shoppingListUnpricedNote(shopping.unpricedCount),
              style: context.text.help,
            ),
          if (review > 0)
            Text(l10n.bakePlanToReview(review), style: context.text.help),
          verticalSpaceS,
          AppButton.primary(
            label: l10n.bakePlanOpenShopping,
            icon: Symbols.shopping_basket_rounded,
            expanded: true,
            onPressed: viewModel.openShopping,
          ),
        ],
      ),
    );
  }
}
