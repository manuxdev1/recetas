import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/ui/theme/theme.dart';

/// Producto de un encargo por entregar: cuánto pide, cuánto hay en casa, cuánto
/// de eso ya es de encargos anteriores y cuánto falta hornear.
class OrderCoverageRow extends StatelessWidget {
  const OrderCoverageRow({super.key, required this.line});

  final OrderLineCoverage line;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final ready = line.toBake == 0;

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
                  color: ready ? tokens.successContainer : colors.tertiary,
                  borderRadius: AppRadius.pillBorder,
                ),
                child: Text(
                  ready ? l10n.orderCovered : l10n.orderToBake(line.toBake),
                  style: context.text.chipSmall.copyWith(
                    color: ready
                        ? tokens.onSuccessContainer
                        : colors.onTertiary,
                  ),
                ),
              ),
            ],
          ),
          Text(
            [
              l10n.orderAtHome(line.atHome),
              if (line.promisedBefore > 0)
                l10n.orderPromisedBefore(line.promisedBefore),
            ].join(' · '),
            style: context.text.help,
          ),
        ],
      ),
    );
  }
}
