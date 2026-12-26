import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_button.dart';
import 'package:recetas/ui/widgets/app_card.dart';
import 'package:recetas/ui/widgets/app_icon.dart';

/// «Cómo se hace» una receta y la página de donde salió. El enlace se copia al
/// tocarlo.
class RecipeNotesCard extends HookWidget {
  const RecipeNotesCard({
    super.key,
    this.notes,
    this.sourceUrl,
    this.collapsible = false,
  });

  final String? notes;
  final String? sourceUrl;

  /// Empieza cerrada, con un botón para verla.
  final bool collapsible;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final open = useState(!collapsible);

    Future<void> copy(String url) async {
      final messenger = ScaffoldMessenger.of(context);
      await Clipboard.setData(ClipboardData(text: url));
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.recipeSourceLinkCopied)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.recipeNotesTitle, style: context.text.heading),
        if (notes case final text?) ...[
          verticalSpaceS,
          if (collapsible)
            AppButton.secondary(
              label: open.value ? l10n.recipeNotesHide : l10n.recipeNotesShow,
              icon: open.value
                  ? Symbols.expand_less_rounded
                  : Symbols.expand_more_rounded,
              expanded: true,
              onPressed: () => open.value = !open.value,
            ),
          if (open.value) ...[
            if (collapsible) verticalSpaceS,
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Text(text, style: context.text.body),
            ),
          ],
        ],
        if (sourceUrl case final url?) ...[
          verticalSpaceS,
          AppCard(
            padding: const EdgeInsets.all(14),
            onTap: () => copy(url),
            child: Row(
              children: [
                AppIcon(
                  Symbols.content_copy_rounded,
                  size: 20,
                  color: context.colors.onSurface,
                ),
                horizontalSpaceM,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.recipeSourceLink(url),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.body,
                      ),
                      if (WebLink.isWikibooks(url))
                        Text(
                          l10n.recipeSourceWikibooks,
                          style: context.text.body,
                        ),
                      Text(l10n.recipeSourceLinkHint, style: context.text.help),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
