import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/ui/theme/theme.dart';

/// Producto de un encargo por entregar: cuánto pide, cuánto hay en casa, cuánto
/// de eso ya es de encargos anteriores, cuánto se está haciendo y cuánto falta
/// hornear.
class OrderCoverageRow extends StatelessWidget {
  const OrderCoverageRow({super.key, required this.line});

  final OrderLineCoverage line;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final (label, background, foreground) = switch (line) {
      OrderLineCoverage(missingAtHome: 0) => (
        l10n.orderCovered,
        tokens.successContainer,
        tokens.onSuccessContainer,
      ),
      OrderLineCoverage(toBake: 0) => (
        l10n.orderInProgress(line.inProgress),
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      _ => (l10n.orderToBake(line.toBake), colors.tertiary, colors.onTertiary),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.xs4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.orderProductUnits(
                  line.needed,
                  line.productName.toLowerCase(),
                ),
                style: context.text.heading,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: AppRadius.pillBorder,
                ),
                child: Text(
                  label,
                  style: context.text.chipSmall.copyWith(color: foreground),
                ),
              ),
            ],
          ),
          Text(
            [
              l10n.orderAtHome(line.atHome),
              if (line.promisedBefore > 0)
                l10n.orderPromisedBefore(line.promisedBefore),
              // Si cubre todo, ya lo dice la etiqueta.
              if (line.inProgress > 0 && line.toBake > 0)
                l10n.orderInProgress(line.inProgress),
            ].join(' · '),
            style: context.text.help,
          ),
        ],
      ),
    );
  }
}
