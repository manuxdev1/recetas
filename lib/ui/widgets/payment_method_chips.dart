import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/ui/widgets/app_chip.dart';

/// Efectivo o transferencia; en pantallas angostas baja a otra línea.
class PaymentMethodChips extends StatelessWidget {
  const PaymentMethodChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final PaymentMethod selected;
  final ValueChanged<PaymentMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppChipGroup<PaymentMethod>.single(
      selected: selected,
      onChanged: onChanged,
      options: [
        AppChipOption(
          value: PaymentMethod.cash,
          label: l10n.salePayCash,
          icon: Symbols.payments_rounded,
        ),
        AppChipOption(
          value: PaymentMethod.transfer,
          label: l10n.salePayTransfer,
          icon: Symbols.phone_iphone_rounded,
        ),
      ],
    );
  }
}
