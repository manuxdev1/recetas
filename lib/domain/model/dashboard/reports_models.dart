import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/model/dashboard/dashboard_snapshot.dart';

/// Período seleccionable en Reportes (S12).
enum ReportPeriod { week, month, previousMonth }

/// Eje de desglose de rentabilidad en Reportes (S12).
enum ReportBreakdownBy { product, batch, place }

/// Fila individual de ganancia o pérdida dentro de S12 Reportes.
class ReportBreakdownRow {
  const ReportBreakdownRow({
    required this.title,
    required this.subtitle,
    required this.profitCup,
    required this.ratio,
    this.isLossSummary = false,
  });

  final String title;
  final String subtitle;
  final int profitCup;
  final double ratio;
  final bool isLossSummary;
}

/// Lo que va dejando cada hora de trabajo en las tandas hechas en el período.
/// Cada tanda cuenta entera y una sola vez, con lo que lleva ganado hasta hoy:
/// repartir sus horas entre las ventas de varios períodos las contaría dos veces.
class WorkTimeSummary {
  const WorkTimeSummary({
    required this.batchesMade,
    required this.batchesCounted,
    required this.minutes,
    required this.profitCup,
  });

  /// Tandas terminadas del período.
  final int batchesMade;

  /// Las que tienen tiempo, costo completo y alguna venta o pérdida.
  final int batchesCounted;
  final int minutes;
  final int profitCup;

  int? get perHourCup =>
      WorkTimeMath.perHourCup(profitCup: profitCup, minutes: minutes);
}

/// Fotografía completa para S12 Reportes en el período elegido.
class ReportsSnapshot {
  const ReportsSnapshot({
    required this.period,
    required this.realProfitCup,
    required this.pocketCup,
    required this.pocketTone,
    required this.byProduct,
    required this.byBatch,
    required this.byPlace,
    required this.workTime,
  });

  final ReportPeriod period;
  final int realProfitCup;
  final int pocketCup;
  final PocketTone pocketTone;
  final List<ReportBreakdownRow> byProduct;
  final List<ReportBreakdownRow> byBatch;
  final List<ReportBreakdownRow> byPlace;
  final WorkTimeSummary workTime;
}
