// Carwash — lib/painel_admin.dart
// Cálculos do painel do administrador: indicadores, pátio, clientes, semanas, serviços, unidades,
// problemas, colaboradores, solicitações e pagamentos.
import 'dart:math';

import 'banco_local.dart';
import 'config.dart';
import 'modelos.dart';
import 'regras_de_negocio.dart';
import 'utilidades.dart';

double sumP(Iterable<Agendamento> a) => a.fold(0, (x, b) => x + b.price);

DateTime weekStart(DateTime d) {
  final x = DateTime(d.year, d.month, d.day);
  return DateTime(x.year, x.month, x.day - (x.weekday - 1)); // a semana começa na segunda-feira
}

class Kpi {
  final double rev;
  final int served, done, eff;
  const Kpi(this.rev, this.served, this.done, this.eff);
}

class ClienteTop {
  final Usuario u;
  int n = 0;
  double total = 0;
  String last = '';
  ClienteTop(this.u);
}

class Semana {
  final String a, z;
  final int n;
  final double rev;
  const Semana(this.a, this.z, this.n, this.rev);
}

class OcupUnidade {
  final String id;
  final int n, free;
  const OcupUnidade(this.id, this.n, this.free);
}

class Pagto {
  final String name;
  final int n;
  final double rev;
  const Pagto(this.name, this.n, this.rev);
}

class AdminStats {
  final Kpi kpi;
  final int nHoje, tom;
  final double recv, avg;
  final List<ClienteTop> clients;
  final List<Semana> weeks;
  final List<(Servico, int)> types;
  final List<OcupUnidade> units;
  final List<Pagto> pays;
  final List<Agendamento> today;
  final int total;
  const AdminStats({
    required this.kpi,
    required this.nHoje,
    required this.recv,
    required this.avg,
    required this.tom,
    required this.clients,
    required this.weeks,
    required this.types,
    required this.units,
    required this.pays,
    required this.today,
    required this.total,
  });
}

AdminStats adminStats() {
  final t = todayKey(), n0 = DateTime.now(), tm = dkey(DateTime(n0.year, n0.month, n0.day + 1));
  final live = D.bookings.where((b) => b.status != 'Cancelado').toList();
  final today = live.where((b) => b.date == t).toList();
  final done = today.where((b) => b.status == 'Concluído').toList();
  final kpi = Kpi(
    sumP(done),
    today.where((b) => b.status != 'Aguardando').length,
    done.length,
    today.isEmpty ? 0 : (done.length / today.length * 100).round(),
  );
  final cl = <String, ClienteTop>{};
  for (final b in live) {
    final u = userById(b.userId);
    if (u == null) continue;
    final c = cl.putIfAbsent(b.userId, () => ClienteTop(u));
    c.n++;
    c.total += b.price;
    if (b.date.compareTo(c.last) > 0 && b.date.compareTo(t) <= 0) c.last = b.date;
  }
  final clients = cl.values.toList()..sort((a, b) => b.total != a.total ? b.total.compareTo(a.total) : b.n - a.n);
  final weeks = <Semana>[];
  final w0 = weekStart(DateTime.now());
  for (var i = 5; i >= 0; i--) {
    final s = DateTime(w0.year, w0.month, w0.day - 7 * i), e = DateTime(s.year, s.month, s.day + 6);
    final a = dkey(s), z = dkey(e);
    final bs = D.bookings.where((b) => b.status == 'Concluído' && b.date.compareTo(a) >= 0 && b.date.compareTo(z) <= 0);
    weeks.add(Semana(a, z, bs.length, sumP(bs)));
  }
  final types = servicos.map((s) => (s, live.where((b) => b.serviceId == s.id).length)).toList()..sort((a, b) => b.$2 - a.$2);
  final units = unidades.map((u) {
    final n = today.where((b) => b.unit == u.id).length;
    return OcupUnidade(u.id, n, slots.length - n);
  }).toList();
  final pays =
      <(String, bool Function(Agendamento))>[
        ('Pix · confirmado', (b) => b.pay == 'pix' && b.paid),
        ('Pix · a confirmar', (b) => b.pay == 'pix' && !b.paid),
        ('Pagar no local · recebido', (b) => b.pay == 'local' && b.paid),
        ('Pagar no local · a receber', (b) => b.pay == 'local' && !b.paid),
      ].map((p) {
        final bs = live.where(p.$2);
        return Pagto(p.$1, bs.length, sumP(bs));
      }).toList();
  return AdminStats(
    kpi: kpi,
    nHoje: today.length,
    recv: sumP(today.where((b) => !b.paid)),
    avg: today.isEmpty ? 0 : sumP(today) / today.length,
    tom: live.where((b) => b.date == tm).length,
    clients: clients.take(5).toList(),
    weeks: weeks,
    types: types,
    units: units,
    pays: pays,
    today: today,
    total: live.length,
  );
}

class StatUnidade {
  final String id;
  final int n, hoje, aguard, andam, conc, canc, prob;
  final double receita, recebido, areceber, total;
  const StatUnidade({
    required this.id,
    required this.n,
    required this.hoje,
    required this.aguard,
    required this.andam,
    required this.conc,
    required this.canc,
    required this.receita,
    required this.recebido,
    required this.areceber,
    required this.total,
    required this.prob,
  });
}

class Mes {
  final String k, label, units;
  final int n, p;
  const Mes(this.k, this.label, this.n, this.p, this.units);
}

class StatColaborador {
  final String n;
  final int conc, hojeC, agora, prob, pref;
  const StatColaborador(this.n, this.conc, this.hojeC, this.agora, this.prob, this.pref);
}

class AdminExtra {
  final List<StatUnidade> un;
  final List<Mes> months;
  final List<Agendamento> probs;
  final List<StatColaborador> staff;
  final int totConc;
  final StatColaborador? top;
  final List<Solicitacao> reqs;
  const AdminExtra(this.un, this.months, this.probs, this.staff, this.totConc, this.top, this.reqs);
}

const _andamento = ['Iniciando', 'Em Lavagem', 'Com Problema'];

AdminExtra adminExtra() {
  final t = todayKey();
  final live = D.bookings.where((b) => b.status != 'Cancelado').toList();
  final un = unidades.map((u) {
    final all = D.bookings.where((b) => b.unit == u.id).toList();
    final bs = all.where((b) => b.status != 'Cancelado').toList();
    return StatUnidade(
      id: u.id,
      n: bs.length,
      hoje: bs.where((b) => b.date == t).length,
      aguard: bs.where((b) => b.status == 'Aguardando').length,
      andam: bs.where((b) => _andamento.contains(b.status)).length,
      conc: bs.where((b) => b.status == 'Concluído').length,
      canc: all.length - bs.length,
      receita: sumP(bs.where((b) => b.status == 'Concluído')),
      recebido: sumP(bs.where((b) => b.paid)),
      areceber: sumP(bs.where((b) => !b.paid)),
      total: sumP(bs),
      prob: bs.where(hadProblem).length,
    );
  }).toList();
  final months = <Mes>[];
  final n0 = DateTime.now();
  for (var i = 5; i >= 0; i--) {
    final d = DateTime(n0.year, n0.month - i, 1), k = '${d.year}-${pad(d.month)}';
    final bs = live.where((b) => b.date.startsWith(k)).toList(), pr = bs.where(hadProblem);
    final byU = <String, int>{};
    for (final b in pr) {
      byU[b.unit] = (byU[b.unit] ?? 0) + 1;
    }
    final ks = byU.keys.toList()..sort((a, b) => byU[b]! - byU[a]!);
    final units = ks.map((u) => '${u.replaceFirst('FMU ', '')} (${byU[u]})').join(', ');
    months.add(Mes(k, mesAno(d), bs.length, pr.length, units.isEmpty ? '—' : units));
  }
  final probs = D.bookings.where((b) => b.status != 'Cancelado' && hadProblem(b)).toList()
    ..sort((a, b) => (b.date + b.time).compareTo(a.date + a.time));
  final st = staff.map((n) {
    final mine = D.bookings.where((b) => b.staff == n && b.status != 'Cancelado').toList();
    return StatColaborador(
      n,
      mine.where((b) => b.status == 'Concluído').length,
      mine.where((b) => b.status == 'Concluído' && b.date == t).length,
      mine.where((b) => _andamento.contains(b.status)).length,
      mine.where(hadProblem).length,
      live.where((b) => b.pref == n).length,
    );
  }).toList()..sort((a, b) => b.conc != a.conc ? b.conc - a.conc : b.agora - a.agora);
  final totConc = st.fold<int>(0, (a, s) => a + s.conc);
  return AdminExtra(
    un,
    months,
    probs,
    st,
    totConc,
    st.isNotEmpty && st.first.conc > 0 ? st.first : null,
    D.requests.toList()..sort((a, b) => b.at - a.at),
  );
}

/// Agendamentos do painel "Agendamentos e códigos de lavagem", com busca e filtros.
List<Agendamento> allList() {
  final f = S.adm, q = f.q.trim().toLowerCase();
  final l = D.bookings.toList()..sort((a, b) => (b.date + b.time).compareTo(a.date + a.time));
  return l.where((b) {
    if (f.unit.isNotEmpty && b.unit != f.unit) return false;
    if (f.status.isNotEmpty && b.status != f.status) return false;
    if (q.isEmpty) return true;
    final v = vehById(b.vehicleId), u = userById(b.userId);
    return [b.code, u?.name, u?.socialName, v?.plate, v?.model].join(' ').toLowerCase().contains(q);
  }).toList();
}

int maxOf(Iterable<int> l) => l.fold(1, max);
