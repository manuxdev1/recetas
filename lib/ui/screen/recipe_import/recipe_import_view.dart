import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/recipe_import/import_line_card.dart';
import 'package:recetas/ui/screen/recipe_import/recipe_import_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Revisión de una receta que llega de fuera, venga de donde venga: compara sus
/// ingredientes con los insumos propios antes de guardarla.
class RecipeImportView extends StackedView<RecipeImportViewModel> {
  const RecipeImportView({super.key, required this.recipe});

  final ImportedRecipe recipe;

  @override
  RecipeImportViewModel viewModelBuilder(BuildContext context) =>
      getIt<RecipeImportViewModel>();

  @override
  void onViewModelReady(RecipeImportViewModel viewModel) =>
      viewModel.init(recipe);

  @override
  Widget builder(
    BuildContext context,
    RecipeImportViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;
    final review = viewModel.review;
    // Toda receta lleva al menos una etapa, como en el editor.
    final stages = recipe.stages.isNotEmpty
        ? recipe.stages
        : [
            RecipeStage(
              index: 1,
              name: l10n.verEditStageDefaultName,
              temperatureNote: l10n.verEditStageDefaultTemp,
              minutes: 20,
            ),
          ];

    return PopScope(
      canPop: !viewModel.isSaving,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppScreenHeader(
                title: l10n.importTitle,
                backIcon: Symbols.close_rounded,
                backTooltip: l10n.actionClose,
                onBack: viewModel.isSaving ? () {} : viewModel.goBack,
              ),
              Expanded(
                child: AppDelayedLoader(
                  isLoading: viewModel.isBusy,
                  hasData: review != null,
                  skeleton: const AppScreenSkeleton(
                    showHeroCard: true,
                    rowCount: 4,
                  ),
                  errorTitle: viewModel.hasError
                      ? l10n.loadingLoadErrorTitle
                      : null,
                  errorBody: viewModel.hasError
                      ? l10n.loadingLoadErrorBody
                      : null,
                  onRetry: viewModel.load,
                  child: review == null
                      ? const SizedBox.shrink()
                      : Column(
                          children: [
                            Expanded(
                              child: _Body(
                                viewModel: viewModel,
                                review: review,
                                stages: stages,
                              ),
                            ),
                            _SaveBar(
                              viewModel: viewModel,
                              review: review,
                              onSave: () => viewModel.save(stages),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.viewModel,
    required this.review,
    required this.stages,
  });

  final RecipeImportViewModel viewModel;
  final RecipeImportReview review;
  final List<RecipeStage> stages;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sameName = viewModel.sameNameProduct;
    final unpriced = review.unpricedNames;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l16,
        AppSpacing.xs4,
        AppSpacing.l16,
        AppSpacing.xl20,
      ),
      children: [
        _SummaryCard(review: review),
        verticalSpaceL,
        if (viewModel.recipe.photoPath case final photo?
            when viewModel.existing == null) ...[
          AppPhotoFrame(
            height: 140,
            showBorder: true,
            image: ProductPhoto.imageFor(photo),
            fallbackLabel: viewModel.name,
          ),
          verticalSpaceM,
        ],
        _NameField(initialValue: viewModel.name, onChanged: viewModel.setName),
        if (sameName != null) ...[
          verticalSpaceM,
          Text(
            l10n.importSameNameTitle(sameName.name),
            style: context.text.heading,
          ),
          for (final (choice, label) in [
            (SameNameChoice.newVersion, l10n.importAsVersion(sameName.name)),
            (SameNameChoice.separate, l10n.importAsSeparate),
          ]) ...[
            verticalSpaceS,
            _ChoiceCard(
              label: label,
              selected: viewModel.sameNameChoice == choice,
              onTap: () => viewModel.setSameNameChoice(choice),
            ),
          ],
        ],
        verticalSpaceL,
        Text(l10n.verDetailIngredientsTitle, style: context.text.heading),
        if (review.missingCount > 1) ...[
          verticalSpaceS,
          AppButton.secondary(
            label: l10n.importAddAllMissing,
            icon: Symbols.shopping_cart_rounded,
            expanded: true,
            onPressed: () => viewModel.edit((r) => r.addAllMissing()),
          ),
        ],
        for (final line in review.lines) ...[
          verticalSpaceS,
          ImportLineCard(
            key: ValueKey(line.id),
            line: line,
            viewModel: viewModel,
          ),
        ],
        if (unpriced.isNotEmpty) ...[
          verticalSpaceM,
          AlertCard(
            kind: AlertKind.collection,
            icon: Symbols.sell_rounded,
            lead: l10n.importUnpricedLead(unpriced.join(', ')),
            body: l10n.importUnpricedBody,
          ),
        ],
        verticalSpaceL,
        _StepperCard(
          label: l10n.verEditYieldTitle,
          hint: viewModel.recipe.expectedYield == null
              ? l10n.importYieldMissing
              : switch (viewModel.recipe.unsureYieldText) {
                  final text? => l10n.importYieldUnsure(text),
                  null => l10n.verEditYieldHint,
                },
          value: viewModel.expectedYield,
          max: 9999,
          onChanged: viewModel.setExpectedYield,
        ),
        // Como otra versión manda lo que ya dice el producto.
        if (viewModel.existing == null) ...[
          verticalSpaceL,
          Text(l10n.prodEditUnitQuestion, style: context.text.heading),
          verticalSpaceS,
          AppChipGroup.single(
            selected: viewModel.unitName,
            onChanged: viewModel.setUnitName,
            options: [
              for (final unit in RecipeImportViewModel.unitNames)
                AppChipOption(
                  value: unit,
                  label: switch (unit) {
                    'rebanada' => l10n.prodEditUnitSlice,
                    'paquete' => l10n.prodEditUnitPack,
                    _ => l10n.prodEditUnitPiece,
                  },
                ),
            ],
          ),
          verticalSpaceL,
          _StepperCard(
            label: l10n.prodEditShelfLifeTitle,
            hint: l10n.prodEditShelfLifeHint,
            value: viewModel.shelfLifeDays,
            max: 365,
            onChanged: viewModel.setShelfLifeDays,
          ),
        ],
        verticalSpaceL,
        Text(l10n.verDetailOvenTitle, style: context.text.heading),
        if (viewModel.recipe.stages.isEmpty)
          Text(l10n.importNoStages, style: context.text.help),
        for (final stage in stages) ...[
          verticalSpaceS,
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stage.name, style: context.text.heading),
                      if (stage.temperatureNote.isNotEmpty)
                        Text(stage.temperatureNote, style: context.text.help),
                    ],
                  ),
                ),
                horizontalSpaceS,
                Text('${stage.minutes} min', style: context.text.heading),
              ],
            ),
          ),
        ],
        if (viewModel.recipe.preparationNotes != null ||
            viewModel.recipe.sourceUrl != null) ...[
          verticalSpaceL,
          RecipeNotesCard(
            notes: viewModel.recipe.preparationNotes,
            sourceUrl: viewModel.recipe.sourceUrl,
            collapsible: true,
          ),
        ],
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.review});

  final RecipeImportReview review;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      variant: AppCardVariant.hero,
      elevated: true,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.importSummary(review.enoughCount, review.lines.length),
            style: context.text.title.copyWith(color: colors.onPrimary),
          ),
          Text(
            context.l10n.importSummaryHint,
            style: context.text.help.copyWith(color: colors.onPrimary),
          ),
        ],
      ),
    );
  }
}

class _NameField extends HookWidget {
  const _NameField({required this.initialValue, required this.onChanged});

  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: useTextEditingController(text: initialValue),
    label: context.l10n.importNameLabel,
    textInputAction: TextInputAction.done,
    onChanged: onChanged,
  );
}

/// El número va debajo del texto: al lado no cabe con la letra grande.
class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.label,
    required this.hint,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.heading),
        verticalSpaceXs,
        Text(hint, style: context.text.help),
        verticalSpaceS,
        AppStepper(
          value: value,
          min: 1,
          max: max,
          keypadTitle: label,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: AppCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          AppCheckbox(checked: selected),
          horizontalSpaceM,
          Expanded(child: Text(label, style: context.text.body)),
        ],
      ),
    ),
  );
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.viewModel,
    required this.review,
    required this.onSave,
  });

  final RecipeImportViewModel viewModel;
  final RecipeImportReview review;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pending = switch (viewModel.pending) {
      ImportPending.empty => l10n.importPendingEmpty,
      ImportPending.ingredients => l10n.importPendingIngredients(
        review.pendingCount,
      ),
      ImportPending.name => l10n.importPendingName,
      ImportPending.sameName => l10n.importPendingSameName,
      null => null,
    };

    return StickyBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pending != null) ...[
            Text(
              pending,
              textAlign: TextAlign.center,
              style: context.text.help,
            ),
            verticalSpaceS,
          ],
          Opacity(
            opacity: pending == null ? 1 : 0.45,
            child: AppSavingButton(
              status: viewModel.saveStatus,
              idleLabel: l10n.importSaveCta,
              savingLabel: l10n.loadingSaving,
              doneLabel: l10n.loadingSaved,
              errorLabel: l10n.importSaveError,
              idleIcon: Symbols.check_rounded,
              onPressed: pending == null ? onSave : null,
            ),
          ),
        ],
      ),
    );
  }
}
