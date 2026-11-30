import 'package:intl/intl.dart';

import 'config.dart';

final _brl = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
String money(num v) => _brl.format(v);

/// Chave de dia usada no banco: aaaa-mm-dd.
String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
DateTime parseDay(String k) => DateTime.parse(k);

const _weekShort = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
String weekdayShort(DateTime d) => _weekShort[d.weekday - 1];

/// "30/11/2026"
String dayBr(String k) => DateFormat('dd/MM/yyyy').format(parseDay(k));

/// "30/11/2026 às 15:30"
String dateTimeBr(DateTime d) => '${DateFormat('dd/MM/yyyy').format(d.toLocal())} às ${DateFormat('HH:mm').format(d.toLocal())}';

/// Os 7 próximos dias, começando em hoje.
List<DateTime> nextDays([DateTime? from, int n = 7]) {
  final b = from ?? DateTime.now();
  return List.generate(n, (i) => DateTime(b.year, b.month, b.day + i));
}

/// Horário que já passou hoje (inclui a hora atual).
bool slotPast(String date, String time, [DateTime? now]) {
  final n = now ?? DateTime.now();
  return date == dayKey(n) && int.parse(time.substring(0, 2)) <= n.hour;
}

/// Gera o código curto do agendamento, ex.: CW-7K2QX.
String newBookingCode(int Function(int) rnd) {
  const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  return 'CW-${List.generate(5, (_) => chars[rnd(chars.length)]).join()}';
}

List<String> get allSlots => AppConfig.slots;
