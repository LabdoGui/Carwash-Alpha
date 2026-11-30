import '../../core/config.dart';
import '../../core/format.dart';
import '../../data/models.dart';

/// Números do painel do administrador.
class AdminStats {
  AdminStats({
    required this.today,
    required this.inProgress,
    required this.problems,
    required this.revenueMonth,
    required this.receivable,
    required this.byStatus,
    required this.byUnit,
  });

  /// Lavagens marcadas para hoje (sem canceladas).
  final int today;

  /// Iniciando ou Em Lavagem agora.
  final int inProgress;
  final int problems;

  /// Valor já recebido dos agendamentos do mês (sem cancelados).
  final double revenueMonth;

  /// Valor ainda a receber (agendamentos ativos não pagos).
  final double receivable;
  final Map<String, int> byStatus;
  final Map<String, int> byUnit;
}

AdminStats computeStats(List<Booking> bookings, DateTime now) {
  final today = dayKey(now);
  final month = today.substring(0, 7);
  final active = bookings.where((b) => !b.canceled).toList();
  final byStatus = {for (final s in Status.all) s: bookings.where((b) => b.status == s).length};
  final byUnit = <String, int>{};
  for (final b in active) {
    byUnit[b.unitId] = (byUnit[b.unitId] ?? 0) + 1;
  }
  return AdminStats(
    today: active.where((b) => b.date == today).length,
    inProgress: active.where((b) => b.status == Status.starting || b.status == Status.washing).length,
    problems: active.where((b) => b.status == Status.problem).length,
    revenueMonth: active.where((b) => b.paid && b.date.startsWith(month)).fold(0.0, (s, b) => s + b.price),
    receivable: active.where((b) => !b.paid).fold(0.0, (s, b) => s + b.price),
    byStatus: byStatus,
    byUnit: Map.fromEntries(byUnit.entries.toList()..sort((a, b) => b.value.compareTo(a.value))),
  );
}
