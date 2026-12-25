import 'package:flutter/material.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/domain/model/commerce/models.dart';

/// Día y hora de entrega como los diría él: «Mañana · 15:00», «sáb, 2 ene».
String orderDueLabel(BuildContext context, CustomerOrder order) {
  final l10n = context.l10n;
  final day = relativeDayLabel(context, order.dueDay);
  final minutes = order.dueMinutes;
  return minutes == null
      ? day
      : l10n.orderDueWithTime(day, QuantityFormat.clock(minutes));
}

/// «Hoy», «Mañana» o la fecha.
String relativeDayLabel(BuildContext context, DateTime day) {
  final l10n = context.l10n;
  final now = DateTime.now();
  final date = DateTime.utc(day.year, day.month, day.day);
  final today = DateTime.utc(now.year, now.month, now.day);
  return switch (date.difference(today).inDays) {
    -1 => l10n.salesDayYesterday,
    0 => l10n.salesDayToday,
    1 => l10n.orderDayTomorrow,
    _ => orderDayLabel(context, day),
  };
}

String orderDayLabel(BuildContext context, DateTime day) =>
    MaterialLocalizations.of(context).formatMediumDate(day);
