import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_card.dart';
import 'package:recetas/ui/widgets/app_icon.dart';
import 'package:recetas/ui/widgets/numeric_keypad.dart';

/// Lo que trabaja y a cuánto le sale la hora, aparte de la ganancia. Solo se
/// muestra si puso en Ajustes lo que vale su hora.
class WorkTimeCard extends StatelessWidget {
  const WorkTimeCard({
    super.key,
    this.title,
    required this.minutes,
    this.perHourCup,
    this.hourlyValueCup,
    this.note,
    this.onTap,
  });

  final String? title;

  /// `null` si no lo ha anotado.
  final int? minutes;

  /// `null` si falta un dato para saberlo; [note] dice cuál.
  final int? perHourCup;
  final int? hourlyValueCup;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final locale = context.localeCode;
    final time = minutes;
    final perHour = perHourCup;
    final value = hourlyValueCup;
    final missing = perHour == null || value == null ? 0 : value - perHour;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIcon(
                Symbols.schedule_rounded,
                size: 22,
                color: colors.onSurface,
              ),
              horizontalSpaceS,
              Expanded(
                child: Text(
                  [
                    title ?? l10n.workTimeTitle,
                    if (time != null) QuantityFormat.workTime(time),
                  ].join(' · '),
                  style: context.text.heading,
                ),
              ),
              if (onTap != null) ...[
                horizontalSpaceS,
                AppIcon(
                  Symbols.edit_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
          if (perHour != null) ...[
            verticalSpaceS,
            _Figure(
              icon: perHour < 0
                  ? Symbols.arrow_downward_rounded
                  : Symbols.arrow_upward_rounded,
              color: perHour < 0 ? colors.error : tokens.onSuccessContainer,
              text: l10n.workTimePerHour(
                MoneyFormat.signedCup(perHour, locale: locale),
              ),
            ),
            if (value != null) ...[
              verticalSpaceXs,
              _Figure(
                icon: missing > 0
                    ? Symbols.remove_circle_rounded
                    : Symbols.check_circle_rounded,
                color: missing > 0 ? colors.error : tokens.onSuccessContainer,
                text: missing > 0
                    ? l10n.workTimeShort(
                        MoneyFormat.cup(missing, locale: locale),
                        MoneyFormat.cup(value, locale: locale),
                      )
                    : l10n.workTimeCovers(
                        MoneyFormat.cup(value, locale: locale),
                      ),
              ),
            ],
          ],
          if (note case final note?) ...[
            verticalSpaceXs,
            Text(note, style: context.text.help),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppIcon(icon, size: 20, color: color),
      horizontalSpaceS,
      Expanded(
        child: Text(
          text,
          style: AppTextStyles.style(
            size: 15,
            weight: FontWeight.w800,
            color: color,
            tabular: true,
          ),
        ),
      ),
    ],
  );
}

/// Pide los minutos de trabajo; 0 los borra y `null` es que cerró sin cambiar.
Future<int?> showWorkMinutesSheet(
  BuildContext context, {
  required int? minutes,
  required String title,
}) {
  final l10n = context.l10n;
  return showNumericKeypadSheet(
    context,
    initialValue: minutes ?? 0,
    title: title,
    suffix: l10n.bakeMinutesShort,
    maxDigits: 3,
    confirmLabel: l10n.actionDone,
    helperBuilder: (value) => value == 0
        ? l10n.workTimeKeypadEmpty
        : l10n.workTimeKeypadHelper(QuantityFormat.workTime(value)),
  );
}
