import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_chip.dart';

/// Hoy, Mañana u Otro día. Los días van en UTC y sin hora.
class DayChips extends StatelessWidget {
  const DayChips({
    super.key,
    required this.day,
    required this.onChanged,
    this.trailing = const [],
  });

  final DateTime? day;
  final ValueChanged<DateTime> onChanged;
  final List<Widget> trailing;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = day;
    final initial = current == null
        ? today
        : DateTime(current.year, current.month, current.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      // Un día que ya pasó se conserva mientras no lo cambie.
      firstDate: initial.isBefore(today) ? initial : today,
      lastDate: DateTime(now.year + 2, now.month, now.day),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null) return;
    final next = DateTime.utc(picked.year, picked.month, picked.day);
    // Aceptar el mismo día no es tocarlo otra vez.
    if (next != current) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    final day = this.day;
    final isOtherDay = day != null && day != today && day != tomorrow;

    return Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        AppChip(
          label: l10n.salesDayToday,
          selected: day == today,
          onTap: () => onChanged(today),
        ),
        AppChip(
          label: l10n.orderDayTomorrow,
          selected: day == tomorrow,
          onTap: () => onChanged(tomorrow),
        ),
        AppChip(
          label: isOtherDay
              ? MaterialLocalizations.of(context).formatMediumDate(day)
              : l10n.orderOtherDay,
          icon: Symbols.calendar_month_rounded,
          selected: isOtherDay,
          onTap: () => _pick(context),
        ),
        ...trailing,
      ],
    );
  }
}
