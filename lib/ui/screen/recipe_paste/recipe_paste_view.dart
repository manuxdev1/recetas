import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/screen/recipe_paste/recipe_paste_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Entrada de una receta de fuera: el enlace de una página o el texto copiado,
/// en el mismo campo.
class RecipePasteView extends StackedView<RecipePasteViewModel> {
  const RecipePasteView({super.key, this.initialText});

  /// Receta que no se pudo leer bien, para completarla aquí.
  final String? initialText;

  @override
  void onViewModelReady(RecipePasteViewModel viewModel) {
    if (initialText case final text?) viewModel.setText(text);
  }

  @override
  RecipePasteViewModel viewModelBuilder(BuildContext context) =>
      getIt<RecipePasteViewModel>();

  @override
  Widget builder(
    BuildContext context,
    RecipePasteViewModel viewModel,
    Widget? child,
  ) => _Body(viewModel: viewModel, initialText: initialText);
}

class _Body extends HookWidget {
  const _Body({required this.viewModel, this.initialText});

  final RecipePasteViewModel viewModel;
  final String? initialText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = useTextEditingController(text: initialText);
    final problem = viewModel.problem;

    // El portapapeles solo se lee cuando lo pide con este botón.
    Future<void> paste() async {
      final messenger = ScaffoldMessenger.of(context);
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text ?? '';
      if (text.trim().isEmpty) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.recipePasteEmptyClipboard)),
        );
        return;
      }
      if (!context.mounted) return;
      // El enlace de donde venía sigue al final: hay que decir de quién es.
      final link = initialText?.split('\n').last ?? '';
      final max = RecipeTextParser.maxLength - link.length - 2;
      // Otro enlace dice por sí mismo de dónde sale.
      final isWhole =
          link.isEmpty || text.contains(link) || WebLink.parse(text) != null;
      controller.text = isWhole
          ? cutText(text, RecipeTextParser.maxLength)
          : '${cutText(text, max)}\n\n$link';
      viewModel.setText(controller.text);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppScreenHeader(
              title: l10n.recipePasteTitle,
              onBack: viewModel.goBack,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.l16,
                  AppSpacing.xs4,
                  AppSpacing.l16,
                  AppSpacing.xl20,
                ),
                children: [
                  if (problem != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: AlertCard(
                        kind: AlertKind.collection,
                        icon: Symbols.error_rounded,
                        lead: l10n.recipePasteErrorLead,
                        body: switch (problem) {
                          RecipeSourceError.offline =>
                            l10n.recipePasteErrorOffline,
                          RecipeSourceError.timeout =>
                            l10n.recipePasteErrorTimeout,
                          RecipeSourceError.notFound =>
                            l10n.recipePasteErrorNotFound,
                          RecipeSourceError.siteFailed =>
                            l10n.recipePasteErrorSite,
                          RecipeSourceError.notAPage =>
                            l10n.recipePasteErrorNotAPage,
                          RecipeSourceError.busy => l10n.recipePasteErrorBusy,
                          RecipeSourceError.noRecipeInPage =>
                            l10n.recipePasteErrorNoRecipe,
                          RecipeSourceError.noRecipeInText =>
                            l10n.recipePasteErrorNoText,
                          RecipeSourceError.failed =>
                            l10n.recipePasteErrorFailed,
                        },
                      ),
                    ),
                    verticalSpaceM,
                  ],
                  AppButton.secondary(
                    label: l10n.recipePasteButton,
                    icon: Symbols.content_paste_rounded,
                    expanded: true,
                    onPressed: viewModel.isReading ? null : paste,
                  ),
                  verticalSpaceL,
                  AppTextField(
                    controller: controller,
                    label: l10n.recipePasteLabel,
                    hint: l10n.recipePasteHint,
                    minLines: 5,
                    maxLines: 12,
                    maxLength: RecipeTextParser.maxLength,
                    enabled: !viewModel.isReading,
                    onChanged: viewModel.setText,
                  ),
                  verticalSpaceS,
                  Text(l10n.recipePasteNote, style: context.text.help),
                ],
              ),
            ),
            StickyBottomBar(
              child: Opacity(
                opacity: viewModel.canRead ? 1 : 0.45,
                child: AppSavingButton(
                  status: viewModel.isReading
                      ? AppSaveStatus.saving
                      : AppSaveStatus.idle,
                  idleLabel: l10n.recipePasteCta,
                  savingLabel: l10n.recipePasteReading,
                  doneLabel: l10n.recipePasteDone,
                  errorLabel: l10n.recipePasteCta,
                  idleIcon: Symbols.arrow_forward_rounded,
                  onPressed: viewModel.canRead ? viewModel.read : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
