import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';

enum ImportLineAction { useOther, addNew, remove }

/// De dónde se trae una receta.
enum RecipeSource { search, web, file }

Future<T?> _showSheet<T>(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext context) children,
}) {
  final animations = context.animations;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.tokens.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: animations.sheetIn,
      reverseDuration: animations.sheetOut,
    ),
    builder: (sheetContext) {
      final colors = sheetContext.colors;
      final side = BorderSide(
        color: colors.outline,
        width: sheetContext.tokens.borderWidth,
      );
      return Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.sheetBorder,
          border: Border(top: side, left: side, right: side),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.l16,
            AppSpacing.m12,
            AppSpacing.l16,
            MediaQuery.paddingOf(sheetContext).bottom + AppSpacing.l16,
          ),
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
              Text(title, style: sheetContext.text.title),
              verticalSpaceM,
              ...children(sheetContext),
            ],
          ),
        ),
      );
    },
  );
}

Future<RecipeSource?> showRecipeSourceSheet(BuildContext context) {
  final l10n = context.l10n;
  return _showSheet(
    context,
    title: l10n.recipeSourceTitle,
    children: (sheet) => [
      for (final (source, icon, label, hint) in [
        (
          RecipeSource.search,
          Symbols.travel_explore_rounded,
          l10n.recipeSourceSearch,
          l10n.recipeSourceSearchHint,
        ),
        (
          RecipeSource.web,
          Symbols.content_paste_rounded,
          l10n.recipeSourceWeb,
          l10n.recipeSourceWebHint,
        ),
        (
          RecipeSource.file,
          Symbols.file_open_rounded,
          l10n.recipeSourceFile,
          l10n.recipeSourceFileHint,
        ),
      ]) ...[
        AppCard(
          padding: const EdgeInsets.all(14),
          onTap: () => Navigator.of(sheet).pop(source),
          child: Row(
            children: [
              AppIcon(icon, color: sheet.colors.onSurface),
              horizontalSpaceM,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: sheet.text.heading),
                    Text(hint, style: sheet.text.help),
                  ],
                ),
              ),
            ],
          ),
        ),
        verticalSpaceS,
      ],
    ],
  );
}

Future<ImportLineAction?> showImportLineActions(
  BuildContext context, {
  required String title,
}) {
  final l10n = context.l10n;
  return _showSheet(
    context,
    title: title,
    children: (sheet) => [
      AppButton.secondary(
        label: l10n.importUseOther,
        icon: Symbols.swap_horiz_rounded,
        expanded: true,
        onPressed: () => Navigator.of(sheet).pop(ImportLineAction.useOther),
      ),
      verticalSpaceS,
      AppButton.secondary(
        label: l10n.importAddNew,
        icon: Symbols.add_rounded,
        expanded: true,
        onPressed: () => Navigator.of(sheet).pop(ImportLineAction.addNew),
      ),
      verticalSpaceS,
      AppButton.text(
        label: l10n.importRemove,
        icon: Symbols.delete_rounded,
        expanded: true,
        onPressed: () => Navigator.of(sheet).pop(ImportLineAction.remove),
      ),
    ],
  );
}

Future<String?> showImportUnitSheet(
  BuildContext context, {
  required String title,
  String? selected,
}) => _showSheet(
  context,
  title: title,
  children: (sheet) => [
    AppChipGroup<String>.single(
      options: [
        for (final unit in UnitConverter.recipeUnits)
          AppChipOption(value: unit, label: unit),
      ],
      selected: selected,
      onChanged: (unit) => Navigator.of(sheet).pop(unit),
    ),
  ],
);

/// Elige entre los insumos de la revisión y devuelve su clave.
Future<String?> showImportSupplySheet(
  BuildContext context, {
  required List<ReviewSupply> supplies,
  String? selected,
}) {
  final l10n = context.l10n;
  final locale = context.localeCode;
  return _showSheet(
    context,
    title: l10n.importPickTitle,
    children: (sheet) => [
      if (supplies.isEmpty) Text(l10n.importPickEmpty, style: sheet.text.body),
      for (final supply in supplies) ...[
        AppCard(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          onTap: () => Navigator.of(sheet).pop(supply.key),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(supply.name, style: sheet.text.heading),
                    Text(
                      supply.isNew
                          ? l10n.importStateAdded
                          : l10n.importPickStock(
                              QuantityFormat.quantityWithUnit(
                                supply.stock,
                                supply.buyUnit,
                                locale: locale,
                              ),
                            ),
                      style: sheet.text.help,
                    ),
                  ],
                ),
              ),
              if (supply.key == selected)
                AppIcon(
                  Symbols.check_rounded,
                  size: 24,
                  color: sheet.colors.onSurface,
                ),
            ],
          ),
        ),
        verticalSpaceS,
      ],
    ],
  );
}
