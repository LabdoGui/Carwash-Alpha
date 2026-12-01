// Carwash — lib/eventos.dart
// O que acontece nos toques que valem para várias telas: entrar, sair, começar um agendamento,
// escolher unidade, reagendar e abrir/fechar as áreas da equipe.
import 'banco_local.dart';
import 'banco_supabase.dart';
import 'janelas.dart';
import 'modelos.dart';
import 'navegacao.dart';
import 'regras_de_negocio.dart';
import 'utilidades.dart';

/// Começa a sessão do cliente e vai para o início.
void startSession(Usuario u) {
  S.user = u;
  if (!SB.on) prefs.setString('carwash.session', u.id);
  S.gv = FormVeiculo();
  S.showForm = false;
  S.resched = null;
  S.draft = Rascunho();
  go('home');
}

Future<void> logout() async {
  releaseHold();
  if (SB.on) await sbEnd();
  S.resched = null;
  S.user = null;
  S.draft = Rascunho();
  prefs.remove('carwash.session');
  go('login');
}

void startBooking() {
  S.draft = Rascunho();
  S.resched = null;
  S.showForm = false;
  S.browse = false;
  go('garage');
}

void openUnits() {
  S.browse = true;
  go('unit');
}

void openPlace(String id, [String tab = 'fotos']) {
  S.place = EstadoLocal(id, tab: tab);
  go('place');
}

/// Escolhe a unidade na lista ou no mapa (durante o agendamento).
void selUnit(String id) {
  releaseHold();
  S.draft.unit = id;
  S.draft.time = null;
  render();
}

/// Toque no pino do mapa.
void mapPick(String id) {
  if (S.screen == 'place') {
    if (S.place?.id != id) {
      S.place = EstadoLocal(id, tab: 'mapa');
      render();
    }
  } else if (S.browse) {
    openPlace(id);
  } else {
    selUnit(id);
  }
}

/// "Agendar nesta unidade" / "Escolher esta unidade".
void pickUnit(String id) {
  if (S.browse) {
    S.browse = false;
    S.resched = null;
    S.showForm = false;
    S.draft = Rascunho(unit: id);
    go('garage');
  } else {
    releaseHold();
    S.draft.unit = id;
    S.draft.time = null;
    go('time');
  }
}

void reschedule(String id) {
  final b = D.bookingById(id);
  if (b == null || b.status != 'Aguardando') {
    toast('Só é possível reagendar antes de a lavagem começar.');
    return;
  }
  releaseHold();
  S.resched = b.id;
  S.draft = Rascunho(vehicleId: b.vehicleId, serviceId: b.serviceId, unit: b.unit, date: b.date, obs: b.obs, pref: b.pref);
  go('time');
}

void doResched() {
  final b = D.bookingById(S.resched), d = S.draft;
  if (b == null || d.time == null || d.date == null) return;
  if (b.status != 'Aguardando') {
    toast('Só é possível reagendar antes de a lavagem começar.');
    go('mybookings');
    return;
  }
  if (!slotFree(b.unit, d.date!, d.time!)) {
    toast('Esse horário acabou de ser ocupado. Escolha outro.');
    d.time = null;
    render();
    return;
  }
  final old = '${brDate(b.date)} às ${b.time}', nw = '${brDate(d.date!)} às ${d.time}';
  b.date = d.date!;
  b.time = d.time!;
  b.log.add(Registro(st: b.status, at: agora(), by: 'Cliente', note: 'Reagendado de $old para $nw'));
  addReq(b, 'Reagendamento', 'De $old para $nw', 'Concluída');
  D.holds.removeWhere((h) => h.userId == S.userId);
  save();
  S.resched = null;
  S.draft = Rascunho();
  toast('Agendamento reagendado para $nw');
  go('mybookings');
}

void openStaff() {
  if (S.staffOk) {
    go('staff');
  } else {
    abrirAcessoColaborador();
  }
}

void openAdmin() {
  if (S.adminOk) {
    go('admin');
  } else {
    abrirAcessoAdmin();
  }
}

Future<void> exitStaff() async {
  if (SB.on) await sbEnd();
  S.staffOk = false;
  S.staffName = '';
  S.staff = EstadoColaborador();
  go('login');
}

Future<void> exitAdmin() async {
  if (SB.on) await sbEnd();
  S.adminOk = false;
  go('login');
}

/// Botão Voltar do topo e o "voltar" do Android.
void voltar() {
  if (S.screen == 'staff') {
    exitStaff();
    return;
  }
  if (S.screen == 'admin') {
    exitAdmin();
    return;
  }
  final to = destinoVoltar();
  if (to != null) go(to);
}
