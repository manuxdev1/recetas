import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/screen/recipe_search/recipe_search_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Buscador de recetas en internet. Lo que se elige pasa por la misma revisión
/// que cualquier receta de fuera.
class RecipeSearchView extends StackedView<RecipeSearchViewModel> {
  const RecipeSearchView({super.key});

  @override
  RecipeSearchViewModel viewModelBuilder(BuildContext context) =>
      getIt<RecipeSearchViewModel>();

  @override
  Widget builder(
    BuildContext context,
    RecipeSearchViewModel viewModel,
    Widget? child,
  ) => _Body(viewModel: viewModel);
}

class _Body extends HookWidget {
  const _Body({required this.viewModel});

  final RecipeSearchViewModel viewModel;

  static const int _maxTerm = 60;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = useTextEditingController();
    final results = viewModel.results;
    final problem = viewModel.problem;

    void search(String term) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (controller.text != term) controller.text = term;
      viewModel.search(term);
    }

    Future<void> open(FoundRecipe found) async {
      if (found.isReadable) {
        viewModel.openRecipe(found);
        return;
      }
      final complete = await showAppConfirmSheet(
        context,
        title: l10n.recipeSearchUnreadableTitle,
        message: l10n.recipeSearchUnreadableBody,
        confirmLabel: l10n.recipeSearchUnreadableOpen,
        cancelLabel: l10n.actionNotNow,
        destructive: false,
      );
      if (complete) viewModel.openAsText(found);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppScreenHeader(
              title: l10n.recipeSearchTitle,
              onBack: viewModel.goBack,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.l16,
                  AppSpacing.xs4,
                  AppSpacing.l16,
                  AppSpacing.xl20 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  AppTextField(
                    controller: controller,
                    label: l10n.recipeSearchLabel,
                    hint: l10n.recipeSearchHint,
                    maxLength: _maxTerm,
                    textInputAction: TextInputAction.search,
                    onSubmitted: search,
                    suffixIcon: IconButton(
                      tooltip: l10n.recipeSearchCta,
                      icon: AppIcon(
                        Symbols.search_rounded,
                        color: context.colors.onSurface,
                      ),
                      onPressed: () => search(controller.text),
                    ),
                  ),
                  verticalSpaceL,
                  if (viewModel.term.isEmpty) ...[
                    Text(l10n.recipeSearchTry, style: context.text.heading),
                    verticalSpaceS,
                    AppChipGroup<String>.single(
                      selected: null,
                      onChanged: search,
                      options: [
                        for (final word in l10n.recipeSearchSuggestions.split(
                          ',',
                        ))
                          AppChipOption(value: word, label: word),
                      ],
                    ),
                    verticalSpaceL,
                  ],
                  for (final found in results) ...[
                    _ResultCard(
                      found: found,
                      owned: viewModel.ownedOf(found),
                      onTap: () => open(found),
                    ),
                    verticalSpaceS,
                  ],
                  if (viewModel.isSearching)
                    _Searching(
                      label: results.isEmpty
                          ? l10n.recipeSearchLoading(viewModel.term)
                          : l10n.recipeSearchLoadingMore,
                      onCancel: viewModel.cancel,
                    )
                  else if (problem != null)
                    Semantics(
                      liveRegion: true,
                      child: AppLoadErrorCard(
                        icon: problem == RecipeSourceError.offline
                            ? Symbols.wifi_off_rounded
                            : Symbols.error_rounded,
                        title: l10n.recipeSearchErrorTitle,
                        message: switch (problem) {
                          RecipeSourceError.offline =>
                            l10n.recipeSearchErrorOffline,
                          RecipeSourceError.timeout =>
                            l10n.recipeSearchErrorTimeout,
                          RecipeSourceError.busy => l10n.recipeSearchErrorBusy,
                          _ => l10n.recipeSearchErrorSite,
                        },
                        onRetry: viewModel.retry,
                      ),
                    )
                  else if (viewModel.hasMore)
                    AppButton.secondary(
                      label: l10n.recipeSearchMore,
                      icon: Symbols.expand_more_rounded,
                      expanded: true,
                      onPressed: viewModel.searchMore,
                    )
                  else if (viewModel.term.isNotEmpty && results.isEmpty)
                    AppEmptyState(
                      icon: Symbols.search_off_rounded,
                      title: l10n.recipeSearchEmptyTitle(viewModel.term),
                      description: l10n.recipeSearchEmptyBody,
                    ),
                  verticalSpaceL,
                  Text(l10n.recipeSearchNote, style: context.text.help),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Searching extends StatelessWidget {
  const _Searching({required this.label, required this.onCancel});

  final String label;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      children: [
        verticalSpaceM,
        const AppBunDots(),
        verticalSpaceS,
        Text(label, textAlign: TextAlign.center, style: context.text.body),
        verticalSpaceS,
        AppButton.text(
          label: context.l10n.actionCancel,
          icon: Symbols.close_rounded,
          onPressed: onCancel,
        ),
      ],
    ),
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.found,
    required this.owned,
    required this.onTap,
  });

  final FoundRecipe found;
  final ({int have, int total})? owned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hint = !found.isReadable
        ? l10n.recipeSearchNoAmounts
        : owned == null
        ? null
        : l10n.importSummary(owned!.have, owned!.total);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(found.name, style: context.text.heading),
                Text(
                  [for (final i in found.recipe.ingredients) i.name].join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.help,
                ),
                if (hint != null) ...[
                  verticalSpaceXs,
                  Text(hint, style: context.text.body),
                ],
              ],
            ),
          ),
          horizontalSpaceS,
          AppIcon(
            Symbols.chevron_right_rounded,
            size: 22,
            color: context.colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
