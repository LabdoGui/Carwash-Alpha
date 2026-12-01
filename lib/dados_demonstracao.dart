// Carwash — lib/dados_demonstracao.dart
// Gera clientes e agendamentos de exemplo para apresentar o painel admin (só no modo local).
import 'banco_local.dart';
import 'banco_supabase.dart';
import 'config.dart';
import 'modelos.dart';
import 'navegacao.dart';
import 'telas/tela_cadastro.dart' show termsV;
import 'utilidades.dart';
import 'validacoes.dart';

/// Gerador de números "aleatórios" sempre igual (mesma semente = mesmos dados).
double Function() mulberry(int seed) {
  var a = seed;
  // multiplicação de 32 bits (como Math.imul do JavaScript), igual no celular e na web
  int imul(int x, int y) {
    final xh = (x >> 16) & 0xffff, xl = x & 0xffff, yh = (y >> 16) & 0xffff, yl = y & 0xffff;
    return (xl * yl + (((xh * yl + xl * yh) & 0xffff) << 16)).toSigned(32);
  }

  int s32(int x) => x.toSigned(32);
  int u32(int x) => x.toUnsigned(32);
  return () {
    a = s32(a + 0x6d2b79f5);
    var t = imul(s32(a ^ (u32(a) >> 15)), s32(1 | a));
    t = s32(s32(t + imul(s32(t ^ (u32(t) >> 7)), s32(61 | t))) ^ t);
    return u32(t ^ (u32(t) >> 14)) / 4294967296;
  };
}

String _slug(String n) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
  const para = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
  final b = StringBuffer();
  for (final ch in n.toLowerCase().split('')) {
    final i = de.indexOf(ch);
    b.write(i >= 0 ? para[i] : ch);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), '.');
}

/// E-mail dos clientes de exemplo: ana.lima.demo@gmail.com, camila.rocha.demo@outlook.com...
String _emailExemplo(String nome, int i) => '${_slug(nome)}.demo@${i % 3 == 2 ? 'outlook.com' : 'gmail.com'}';

/// Cria a conta de cliente de demonstração no modo só local (no Supabase ela já existe).
void garantirContaDemo() {
  if (SB.on || D.users.any((u) => u.email == demoEmail)) return;
  final now = agora();
  D.users.add(
    Usuario(
      id: 'conta-demo',
      name: demoNome,
      email: demoEmail,
      phone: demoCelular,
      hash: hashPw(demoEmail, demoSenha),
      termsAt: now,
      termsV: termsV,
      createdAt: now,
    ),
  );
  if (!D.vehicles.any((v) => v.id == 'demo-carro' || v.plate == 'DEM2A26')) {
    D.vehicles.add(
      Veiculo(id: 'demo-carro', userId: 'conta-demo', cat: 'Carro', sub: 'Hatch', model: 'Onix', color: 'Prata', plate: 'DEM2A26'),
    );
  }
  save();
}

bool seedDemo() {
  if (SB.on) {
    toast('Os dados de demonstração só funcionam no modo local (sem Supabase).');
    return false;
  }
  clearDemo();
  final rnd = mulberry(20261009);
  T pick<T>(List<T> a) => a[(rnd() * a.length).floor()];
  final names = [
    'Ana Lima',
    'Bruno Carvalho',
    'Camila Rocha',
    'Diego Martins',
    'Eduarda Nunes',
    'Felipe Araújo',
    'Gabriela Souza',
    'Henrique Faria',
    'Isabela Duarte',
    'João Pedro Alves',
  ];
  const social = {1: 'Bruna Carvalho', 6: 'Gabriel Souza'};
  final now = agora();
  final users = [
    for (var i = 0; i < names.length; i++)
      Usuario(
        id: 'du$i',
        name: names[i],
        socialName: social[i] ?? '',
        useSocial: social[i] != null,
        termsAt: now - (10 + i) * 86400000,
        termsV: termsV,
        email: _emailExemplo(names[i], i),
        hash: hashPw(_emailExemplo(names[i], i), demoSenhaExemplos), // dá para entrar com eles (senha Demo@2026)
        phone: '(11) 9${8000 + i * 137}-${1000 + i * 311}',
        createdAt: now - (10 + i) * 86400000,
        demo: true,
      ),
  ];
  const letras = 'ABCDEFGHJKLMNOPRSTUVWXYZ';
  final l = letras.split('');
  String plate() => '${pick(l)}${pick(l)}${pick(l)}${(rnd() * 10).floor()}${pick(l)}${(rnd() * 10).floor()}${(rnd() * 10).floor()}';
  const m = {
    'Sedan': ['Corolla', 'Civic', 'Virtus', 'Cruze'],
    'Hatch': ['Onix', 'HB20', 'Polo', 'Argo'],
    'SUV': ['Creta', 'T-Cross', 'Compass', 'Tracker'],
    'Custom': ['Meteor 350', 'Shadow 600', 'Vulcan S'],
    'Esportiva': ['CBR 500R', 'Ninja 400', 'YZF-R3'],
  };
  const probsTxt = [
    'Risco antigo na porta traseira; cliente avisado',
    'Mancha no tapete que não saiu',
    'Falta de água na unidade durante a lavagem',
    'Rodas com ferrugem superficial',
    'Bancos de couro ressecados; aplicado hidratante',
    'Máquina de polimento falhou',
    'Vazamento de óleo no motor do veículo',
    'Cliente chegou 20 min atrasado e o horário apertou',
  ];
  const cs = ['Branco', 'Preto', 'Prata', 'Cinza', 'Vermelho', 'Azul', 'Verde'];
  final vehicles = <Veiculo>[];
  for (var i = 0; i < users.length; i++) {
    final n = rnd() < 0.4 ? 2 : 1;
    for (var k = 0; k < n; k++) {
      final moto = rnd() < 0.35, cat = moto ? 'Moto' : 'Carro', sub = pick(subs[cat]!);
      vehicles.add(
        Veiculo(
          id: 'dv${i}_$k',
          userId: users[i].id,
          cat: cat,
          sub: sub,
          model: pick(m[sub]!),
          color: pick(cs),
          plate: plate(),
          demo: true,
        ),
      );
    }
  }
  final used = D.vehicles.map((v) => v.plate).toSet();
  for (final v in vehicles) {
    while (used.contains(v.plate)) {
      v.plate = plate();
    }
    used.add(v.plate);
  }
  const w = [
    ('express', 0.12),
    ('ecologica', 0.08),
    ('ducha', 0.2),
    ('simples', 0.22),
    ('completa', 0.18),
    ('motor', 0.04),
    ('higien', 0.06),
    ('bancos', 0.03),
    ('couro', 0.02),
    ('farois', 0.02),
    ('polimento', 0.02),
    ('cristal', 0.01),
  ];
  String svc() {
    final r = rnd();
    var a = 0.0;
    for (final (id, p) in w) {
      a += p;
      if (r < a) return id;
    }
    return 'ducha';
  }

  final bookings = <Agendamento>[];
  final busy = <String>{};
  final n0 = DateTime.now();
  var bi = 0;
  Agendamento add(String date, String time, String unit, String status, String pay, Veiculo v, String sid, {bool prob = false}) {
    final u = users.firstWhere((x) => x.id == v.userId);
    var sv = servicos.firstWhere((x) => x.id == sid);
    if (sv.only != null && sv.only != v.cat) sv = servicos.firstWhere((x) => x.id == 'simples');
    final p = date.split('-').map(int.parse).toList();
    final at = DateTime(p[0], p[1], p[2], int.parse(time.substring(0, 2))).millisecondsSinceEpoch;
    bi++;
    final paid = pay == 'local' ? status == 'Concluído' : status != 'Aguardando' || rnd() < 0.5;
    final worked = ['Iniciando', 'Em Lavagem', 'Com Problema', 'Concluído'].contains(status);
    final st = worked ? pick(staff) : '', pref = rnd() < 0.55 ? pick(staff) : '';
    final log = [Registro(st: 'Aguardando', at: at - 86400000, by: 'Sistema', note: 'Agendamento confirmado')];
    var problem = '';
    if (worked) {
      log.add(Registro(st: 'Iniciando', at: at + 5 * 60000, by: st));
      if (status == 'Com Problema' || prob) {
        problem = pick(probsTxt);
        log.add(Registro(st: 'Com Problema', at: at + 20 * 60000, by: st, note: problem));
      }
      if (status == 'Concluído') {
        log.add(Registro(st: 'Concluído', at: at + 50 * 60000, by: st));
      } else if (status == 'Em Lavagem') {
        log.add(Registro(st: 'Em Lavagem', at: at + 10 * 60000, by: st));
      }
    }
    if (status == 'Cancelado') log.add(Registro(st: 'Cancelado', at: at - 3600000, by: 'Cliente', note: 'Cancelado pelo cliente'));
    final b = Agendamento(
      id: 'db$bi',
      code: 'CW-D${bi.toString().padLeft(4, '0')}',
      userId: u.id,
      vehicleId: v.id,
      serviceId: sv.id,
      price: sv.price,
      unit: unit,
      date: date,
      time: time,
      status: status,
      pay: pay,
      paid: paid,
      paidAt: paid ? at : null,
      staff: st.isEmpty ? null : st,
      pref: pref,
      problem: problem.isEmpty ? null : problem,
      log: log,
      createdAt: at - 86400000,
      demo: true,
    );
    bookings.add(b);
    return b;
  }

  String? free(String date, String unit) {
    for (var t = 0; t < 30; t++) {
      final h = pick(slots), k = date + unit + h;
      if (!busy.contains(k) && !D.bookings.any((b) => b.date == date && b.unit == unit && b.time == h)) {
        busy.add(k);
        return h;
      }
    }
    return null;
  }

  for (var off = -41; off <= -1; off++) {
    final d = DateTime(n0.year, n0.month, n0.day + off), date = dkey(d), wd = d.weekday % 7;
    final n = wd == 6
        ? 3 + (rnd() * 3).floor()
        : wd == 0
        ? 1 + (rnd() * 2).floor()
        : 1 + (rnd() * 4).floor();
    for (var i = 0; i < n; i++) {
      final unit = pick(unidades).id, h = free(date, unit);
      if (h == null) continue;
      final st = rnd() < 0.04 ? 'Cancelado' : 'Concluído';
      add(date, h, unit, st, rnd() < 0.3 ? 'local' : 'pix', pick(vehicles), svc(), prob: st == 'Concluído' && rnd() < 0.09);
    }
  }
  final hoje = dkey(n0), tm = dkey(DateTime(n0.year, n0.month, n0.day + 1));
  const today = [
    ('08:00', 'FMU Liberdade', 'Concluído', 'pix'),
    ('09:00', 'FMU Santo Amaro', 'Concluído', 'local'),
    ('10:00', 'FMU Liberdade', 'Concluído', 'pix'),
    ('11:00', 'FMU Santo Amaro', 'Em Lavagem', 'pix'),
    ('13:00', 'FMU Liberdade', 'Com Problema', 'local'),
    ('14:00', 'FMU Santo Amaro', 'Aguardando', 'pix'),
    ('16:00', 'FMU Liberdade', 'Aguardando', 'local'),
  ];
  const sv7 = ['simples', 'completa', 'ducha', 'higien', 'completa', 'simples', 'ducha'];
  final used2 = D.bookings.where((b) => b.date == hoje).toList();
  for (var i = 0; i < today.length; i++) {
    final t = today[i];
    if (used2.any((b) => b.unit == t.$2 && b.time == t.$1)) continue;
    busy.add(hoje + t.$2 + t.$1);
    add(hoje, t.$1, t.$2, t.$3, t.$4, vehicles[(i * 2) % vehicles.length], sv7[i]);
  }
  const amanha = [('09:00', 'FMU Liberdade'), ('11:00', 'FMU Liberdade'), ('14:00', 'FMU Liberdade'), ('10:00', 'FMU Santo Amaro')];
  for (var i = 0; i < amanha.length; i++) {
    final t = amanha[i];
    if (D.bookings.any((b) => b.date == tm && b.unit == t.$2 && b.time == t.$1)) continue;
    busy.add(tm + t.$2 + t.$1);
    add(tm, t.$1, t.$2, 'Aguardando', i.isOdd ? 'local' : 'pix', vehicles[(i * 3 + 1) % vehicles.length], svc());
  }
  final reqs = <Solicitacao>[];
  void rq(Agendamento? b, String type, String text, String status, int ago) {
    if (b == null) return;
    reqs.add(
      Solicitacao(
        id: 'dr${reqs.length}',
        bookingId: b.id,
        userId: b.userId,
        code: b.code,
        type: type,
        text: text,
        at: agora() - ago * 3600000,
        status: status,
        unit: b.unit,
        demo: true,
      ),
    );
  }

  final past = bookings.where((b) => b.status == 'Concluído').toList();
  final canc = bookings.where((b) => b.status == 'Cancelado' && b.pay == 'pix').toList();
  final todayB = bookings.where((b) => b.date == hoje).toList();
  Agendamento? at(List<Agendamento> l, int i) => i >= 0 && i < l.length ? l[i] : null;
  rq(at(past, past.length - 4), 'Reclamação', 'A lavagem deixou marcas de água nos vidros.', 'Em análise', 20);
  rq(at(past, past.length - 12), 'Reclamação', 'O serviço demorou mais do que o combinado.', 'Concluída', 90);
  rq(at(todayB, 5), 'Fale conosco', 'Vou me atrasar uns 10 minutos, tudo bem?', 'Em análise', 1);
  rq(at(canc, 0), 'Estorno', 'Estorno solicitado automaticamente no cancelamento.', 'Em análise', 30);
  rq(at(past, past.length - 20), 'Reagendamento', 'Reagendado para outro dia a pedido do cliente.', 'Concluída', 200);
  D.users.addAll(users);
  D.vehicles.addAll(vehicles);
  D.bookings.addAll(bookings);
  D.requests.addAll(reqs);
  save();
  return true;
}

void clearDemo() {
  D.users.removeWhere((x) => x.demo);
  D.vehicles.removeWhere((x) => x.demo);
  D.bookings.removeWhere((x) => x.demo);
  D.requests.removeWhere((x) => x.demo);
  save();
}
