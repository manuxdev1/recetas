import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/screen/recipe_import/recipe_import_sheets.dart';
import 'package:recetas/ui/screen/recipe_import/recipe_import_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';

/// Un ingrediente de la receta: si lo tiene, cuánto lleva y qué falta decidir.
class ImportLineCard extends StatelessWidget {
  const ImportLineCard({
    super.key,
    required this.line,
    required this.viewModel,
  });

  final ReviewLine line;
  final RecipeImportViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeCode;
    final review = viewModel.review!;
    final state = review.stateOf(line);
    final supply = review.supplyOf(line);
    final name = line.source.name;
    final unit = line.unit;
    final answered = review.answeredEquivalence(line);
    final difference = review.measureDifference(line);

    String amount(double value, String unit) =>
        QuantityFormat.quantityWithUnit(value, unit, locale: locale);

    Future<void> askQuantity() async {
      final value = await showDecimalKeypadSheet(
        context,
        initialValue: line.quantity ?? 1,
        title: l10n.verEditKeypadQuestion(name.toLowerCase()),
        suffix: unit,
      );
      if (value != null) {
        viewModel.edit((r) => r.setQuantity(line.id, value));
      }
    }

    Future<void> askUnit() async {
      final value = await showImportUnitSheet(
        context,
        title: l10n.importUnitTitle(name.toLowerCase()),
        selected: unit,
      );
      if (value != null) viewModel.edit((r) => r.setUnit(line.id, value));
    }

    Future<void> askEquivalence() async {
      final value = await showDecimalKeypadSheet(
        context,
        initialValue: answered ?? review.suggestedEquivalence(line) ?? 0,
        title: l10n.supplyEditKeypadConvTitle(unit!, supply!.buyUnit),
        suffix: unit,
      );
      if (value != null) {
        viewModel.edit((r) => r.setEquivalence(line.id, value));
      }
    }

    Future<void> pickSupply() async {
      final key = await showImportSupplySheet(
        context,
        supplies: review.supplies,
        selected: line.supplyKey,
      );
      if (key != null) viewModel.edit((r) => r.assign(line.id, key));
    }

    Future<void> addNew() async {
      final input = await showNewSupplySheet(
        context,
        forRecipe: (name: name, buyUnit: review.defaultBuyUnit(line)),
      );
      if (input == null) return;
      viewModel.edit(
        (r) => r.addNew(
          line.id,
          name: input.name,
          buyUnit: input.buyUnit,
          priceCup: input.initialPriceCup,
          toBuy: input.toBuy,
        ),
      );
    }

    void remove() {
      (ReviewLine, int)? removed;
      viewModel.edit((r) => removed = r.remove(line.id));
      if (removed case (final removedLine, final index)) {
        showUndoSnack(
          context,
          message: l10n.verEditRemovedSnack(name),
          onUndo: () => viewModel.edit((r) => r.restore(removedLine, index)),
        );
      }
    }

    Future<void> openActions() async {
      final action = await showImportLineActions(context, title: name);
      if (!context.mounted) return;
      switch (action) {
        case ImportLineAction.useOther:
          await pickSupply();
        case ImportLineAction.addNew:
          await addNew();
        case ImportLineAction.remove:
          remove();
        case null:
          break;
      }
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _StatePill(state: state),
                ),
              ),
              AppIconButton(
                icon: Symbols.more_vert_rounded,
                semanticLabel: l10n.importMore(name),
                outlined: false,
                onPressed: openActions,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(name, style: context.text.heading),
                for (final note in [
                  if (supply != null &&
                      plainText(supply.name) != plainText(name))
                    l10n.importUses(supply.name),
                  // El texto original ayuda cuando algo no se entendió o se
                  // convirtió.
                  if (line.source.quantity == null ||
                      line.source.unit == null ||
                      line.source.isInterpreted)
                    l10n.importOriginal(line.source.originalText),
                  if (state == ImportLineState.low && unit != null)
                    l10n.importShortage(
                      amount(review.shortageInLineUnit(line), unit),
                    ),
                  if (state == ImportLineState.toBuy) l10n.importToBuyNote,
                  if (supply != null && review.isShared(line))
                    l10n.importShared(supply.name),
                  if (difference != null && unit != null)
                    l10n.importMeasureNote(
                      amount(difference.theirs, unit),
                      supply!.buyUnit,
                      amount(difference.mine, unit),
                    ),
                  if (state == ImportLineState.needsEquivalence)
                    l10n.importEquivalenceBody(
                      supply!.name,
                      supply.buyUnit,
                      unit!,
                    ),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(note, style: context.text.help),
                  ),
                verticalSpaceS,
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ValuePill(
                      label: switch (line.quantity) {
                        final q? => QuantityFormat.decimal(q, locale: locale),
                        null => l10n.importQuantityHint,
                      },
                      missing: line.quantity == null,
                      onTap: askQuantity,
                    ),
                    _ValuePill(
                      label: unit ?? l10n.importUnitHint,
                      missing: unit == null,
                      onTap: askUnit,
                    ),
                    if (supply != null &&
                        unit != null &&
                        (answered != null ||
                            state == ImportLineState.needsEquivalence))
                      _ValuePill(
                        label: l10n.importEquivalence(
                          supply.buyUnit,
                          answered == null
                              ? '?'
                              : QuantityFormat.decimal(
                                  answered,
                                  locale: locale,
                                ),
                          unit,
                        ),
                        missing: answered == null,
                        onTap: askEquivalence,
                      ),
                  ],
                ),
                if (state == ImportLineState.needsMatch) ...[
                  for (final candidate in review.candidatesOf(line)) ...[
                    verticalSpaceS,
                    AppButton.secondary(
                      label: l10n.importCandidate(candidate.name),
                      icon: Symbols.check_rounded,
                      expanded: true,
                      onPressed: () => viewModel.edit(
                        (r) => r.assign(line.id, candidate.key),
                      ),
                    ),
                  ],
                  verticalSpaceXs,
                  AppButton.text(
                    label: l10n.importNoCandidate,
                    expanded: true,
                    onPressed: () =>
                        viewModel.edit((r) => r.rejectCandidates(line.id)),
                  ),
                ],
                if (state == ImportLineState.missing) ...[
                  verticalSpaceS,
                  AppButton.secondary(
                    label: l10n.importBuy,
                    icon: Symbols.shopping_cart_rounded,
                    expanded: true,
                    onPressed: () => viewModel.edit(
                      (r) => r.addNew(
                        line.id,
                        name: name,
                        buyUnit: r.defaultBuyUnit(line),
                        toBuy: true,
                      ),
                    ),
                  ),
                  verticalSpaceXs,
                  AppButton.text(
                    label: l10n.importUseOther,
                    expanded: true,
                    onPressed: pickSupply,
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

class _StatePill extends StatelessWidget {
  const _StatePill({required this.state});

  final ImportLineState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;

    final (icon, label) = switch (state) {
      ImportLineState.enough => (
        Symbols.check_circle_rounded,
        l10n.importStateEnough,
      ),
      ImportLineState.low => (
        Symbols.trending_down_rounded,
        l10n.importStateLow,
      ),
      ImportLineState.missing => (
        Symbols.cancel_rounded,
        l10n.importStateMissing,
      ),
      ImportLineState.toBuy => (
        Symbols.shopping_cart_rounded,
        l10n.importStateToBuy,
      ),
      ImportLineState.added => (
        Symbols.add_circle_rounded,
        l10n.importStateAdded,
      ),
      ImportLineState.needsMatch => (
        Symbols.help_rounded,
        l10n.importStateMatch,
      ),
      ImportLineState.needsQuantity => (
        Symbols.help_rounded,
        l10n.importStateQuantity,
      ),
      ImportLineState.needsUnit => (Symbols.help_rounded, l10n.importStateUnit),
      ImportLineState.needsEquivalence => (
        Symbols.help_rounded,
        l10n.importStateEquivalence,
      ),
    };
    final (bg, fg) = switch (state) {
      ImportLineState.enough => (
        tokens.successContainer,
        tokens.onSuccessContainer,
      ),
      ImportLineState.missing => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      ImportLineState.low || ImportLineState.toBuy || ImportLineState.added => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      _ => (colors.tertiary, colors.onTertiary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.pillBorder),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 18, color: fg),
          horizontalSpace(6),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.style(
                size: 13,
                weight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dato que se cambia tocándolo; resaltado si falta.
class _ValuePill extends StatelessWidget {
  const _ValuePill({
    required this.label,
    required this.missing,
    required this.onTap,
  });

  final String label;
  final bool missing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Pressable(
      onTap: onTap,
      hasShadow: false,
      borderRadius: AppRadius.pillBorder,
      backgroundColor: missing ? colors.tertiary : colors.surfaceContainerLow,
      borderColor: colors.outline,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 64,
          minHeight: AppSpacing.minTouch48,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: AppTextStyles.style(
                size: 16,
                weight: FontWeight.w800,
                color: missing ? colors.onTertiary : colors.onSurface,
                tabular: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
