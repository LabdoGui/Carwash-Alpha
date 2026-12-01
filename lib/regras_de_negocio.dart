// Carwash — lib/regras_de_negocio.dart
// Regras do negócio: horários livres/ocupados, reserva de 15 min, criar agendamento, mudar status, pagamentos.
import 'banco_local.dart';
import 'banco_supabase.dart';
import 'config.dart';
import 'modelos.dart';
import 'navegacao.dart';
import 'utilidades.dart';

List<Veiculo> myVehicles() => D.vehicles.where((v) => v.userId == S.userId).toList();
Veiculo? vehById(String? id) => D.vehById(id);
Servico? svcById(String? id) => achar(servicos, (s) => s.id == id);
Usuario? userById(String? id) => D.userById(id);
Unidade? unitById(String? id) => achar(unidades, (u) => u.id == id);
String dispName(Usuario? u) => u?.dispName ?? '';
bool hadProblem(Agendamento b) => (b.problem ?? '').isNotEmpty || b.log.any((l) => l.st == 'Com Problema');

/// Horários ocupados por outros clientes, vindos do servidor (só com o Supabase ligado).
bool takenAt(String unit, String date, String time) => SB.on && SB.taken.any((x) => x.unit == unit && x.date == date && x.time == time);
bool bookedAt(String unit, String date, String time) =>
    takenAt(unit, date, time) || D.bookings.any((b) => b.unit == unit && b.date == date && b.time == time && b.status != 'Cancelado');
bool heldAt(String unit, String date, String time) =>
    D.holds.any((h) => h.unit == unit && h.date == date && h.time == time && h.exp > agora() && h.userId != S.userId);
bool slotTaken(String unit, String date, String time) => bookedAt(unit, date, time) || heldAt(unit, date, time);
bool slotPast(String date, String time) => date == todayKey() && int.parse(time.substring(0, 2)) <= DateTime.now().hour;
bool slotFree(String unit, String date, String time) => !slotTaken(unit, date, time) && !slotPast(date, time);

class OpcaoData {
  final String k, wd;
  final int day, free;
  const OpcaoData(this.k, this.day, this.wd, this.free);
}

/// Os próximos 7 dias, com quantos horários livres cada um tem.
List<OpcaoData> dateOptions(String unit) {
  final base = DateTime.now();
  return List.generate(7, (i) {
    final d = DateTime(base.year, base.month, base.day + i), k = dkey(d);
    return OpcaoData(k, d.day, wkShort(k), slots.where((t) => slotFree(unit, k, t)).length);
  });
}

/// Libera a reserva de horário do cliente (e limpa as vencidas).
void releaseHold() {
  if (S.user == null) return;
  final antes = D.holds.length;
  D.holds.removeWhere((h) => h.userId == S.userId || h.exp <= agora());
  if (D.holds.length != antes) save();
}

/// Reserva o horário escolhido por 15 min: some para os outros clientes enquanto a pessoa paga.
void holdSlot() {
  final d = S.draft;
  if (S.user == null || d.unit == null || d.date == null || d.time == null) return;
  D.holds.removeWhere((h) => h.userId == S.userId || h.exp <= agora());
  if (slotTaken(d.unit!, d.date!, d.time!)) {
    toast('Esse horário acabou de ser ocupado. Escolha outro.');
    d.time = null;
    save();
    return;
  }
  D.holds.add(Reserva(id: uid(), unit: d.unit!, date: d.date!, time: d.time!, userId: S.userId!, exp: agora() + pixMinutes * 60000));
  save();
}

/// Cria o agendamento a partir do rascunho. Devolve null se algo mudou no caminho.
Agendamento? createBooking(String pay, bool paid, {String? pixTxid}) {
  final d = S.draft, v = vehById(d.vehicleId), sv = svcById(d.serviceId);
  if (v == null || sv == null || d.unit == null || d.date == null || d.time == null || S.user == null) {
    go('garage');
    return null;
  }
  if (!slotFree(d.unit!, d.date!, d.time!)) {
    toast('Esse horário acabou de ser ocupado. Escolha outro.');
    d.time = null;
    go('time');
    return null;
  }
  String code;
  do {
    code = 'CW-${randomBase36(5).toUpperCase()}';
  } while (D.bookings.any((x) => x.code == code));
  final now = agora();
  final b = Agendamento(
    id: uid(),
    code: code,
    userId: S.userId!,
    vehicleId: v.id,
    serviceId: sv.id,
    price: sv.price,
    unit: d.unit!,
    date: d.date!,
    time: d.time!,
    obs: d.obs.trim(),
    pref: d.pref,
    status: 'Aguardando',
    log: [Registro(st: 'Aguardando', at: now, by: 'Sistema', note: 'Agendamento confirmado')],
    pay: pay,
    paid: paid,
    paidAt: paid ? now : null,
    pixTxid: pixTxid,
    createdAt: now,
  );
  D.holds.removeWhere((h) => h.userId == S.userId);
  D.bookings.add(b);
  save();
  S.lastId = b.id;
  return b;
}

/// Muda o status da lavagem e registra no histórico.
void setStatus(Agendamento b, String st, String note, String by) {
  b.status = st;
  b.log.add(Registro(st: st, at: agora(), by: by, note: note));
  if (staff.contains(by) && (b.staff == null || st == 'Iniciando')) b.staff = by;
  if (st == 'Com Problema') b.problem = note.isNotEmpty ? note : (b.problem ?? '');
  if (st == 'Iniciando' && b.arrivedAt == null) b.arrivedAt = agora();
  if (b.pay == 'local') {
    if (st == 'Concluído' && !b.paid) {
      b.paid = true;
      b.paidAt = agora();
    } else if (st != 'Concluído' && b.paid) {
      b.paid = false;
      b.paidAt = null;
    }
  }
}

void addReq(Agendamento b, String type, String text, [String status = 'Em análise']) {
  D.requests.add(
    Solicitacao(
      id: uid(),
      bookingId: b.id,
      userId: b.userId,
      code: b.code,
      type: type,
      text: text,
      at: agora(),
      status: status,
      unit: b.unit,
      demo: b.demo,
    ),
  );
}

/// Confirma o recebimento do Pix (admin ou colaborador).
void confirmPix(String id, String by) {
  final b = D.bookingById(id);
  if (b == null || b.paid) return;
  b.paid = true;
  b.paidAt = agora();
  b.log.add(Registro(st: b.status, at: agora(), by: by, note: 'Pagamento Pix confirmado'));
  save();
  render();
  toast('Pagamento Pix confirmado');
}

String payLabel(Agendamento b) => b.pay == 'pix'
    ? 'Pix'
    : b.pay == 'cartao'
    ? 'Cartão'
    : 'Pagar no local';
String payFull(Agendamento b) =>
    b.pay == 'cartao' && b.cardLast4 != null ? 'Cartão ${b.cardBrand ?? ''} (final ${b.cardLast4})' : payLabel(b);
String payShort(Agendamento b) => b.paid ? 'pago' : 'a receber';
String payState(Agendamento b) => b.paid
    ? 'Pagamento realizado em ${fmtDT(b.paidAt ?? b.createdAt ?? agora())}'
    : b.pay == 'pix'
    ? 'Pix informado — aguardando confirmação da equipe'
    : 'Pagamento a realizar no local';

/// Classe de cor do status: ok, info, bad ou warn.
String stCls(String s) => s == 'Concluído'
    ? 'ok'
    : s == 'Em Lavagem' || s == 'Iniciando'
    ? 'info'
    : s == 'Cancelado' || s == 'Com Problema'
    ? 'bad'
    : 'warn';

/// Texto do problema registrado (ou a última nota "Com Problema" do histórico).
String probText(Agendamento b) {
  if ((b.problem ?? '').isNotEmpty) return b.problem!;
  final l = b.log.where((l) => l.st == 'Com Problema').toList();
  return l.isNotEmpty && l.last.note.isNotEmpty ? l.last.note : 'Sem descrição';
}

/// Busca o agendamento pelo código (aceita com ou sem "CW-").
Agendamento? findBooking(String raw) {
  final c = raw.toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (c.isEmpty) return null;
  return achar(D.bookings, (b) => b.code == c) ?? achar(D.bookings, (b) => b.code == 'CW-$c');
}

const statusMsg = {
  'Aguardando': 'Aguardando o horário do seu agendamento.',
  'Iniciando': 'O colaborador está iniciando a sua lavagem.',
  'Em Lavagem': 'Seu veículo está sendo lavado agora.',
  'Com Problema': 'Houve um problema na lavagem. A equipe vai falar com você.',
  'Concluído': 'Lavagem concluída. Seu veículo está pronto!',
  'Cancelado': 'Este agendamento foi cancelado.',
};

/// É a hora (ou a lavagem está em andamento): o cartão fica destacado.
bool inWindow(Agendamento b) =>
    ['Iniciando', 'Em Lavagem', 'Com Problema'].contains(b.status) ||
    (b.status == 'Aguardando' && b.date == todayKey() && DateTime.now().hour >= int.parse(b.time.substring(0, 2)));
