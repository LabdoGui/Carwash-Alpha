// Carwash — lib/banco_supabase.dart
// Sincroniza os dados com o Supabase (PostgreSQL + login) usando só HTTP (sem biblioteca do Supabase).
// SÓ FUNCIONA se supabaseUrl e supabaseKey (lib/config.dart) estiverem preenchidos; vazios, o app segue 100% local.
// Como funciona: o app continua lendo e gravando em D (cache no aparelho); este arquivo envia para o servidor
// só o que mudou (sbPushNow) e traz do servidor o que há de novo (sbPull). Esquema do banco: docs/banco-de-dados.sql.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'banco_local.dart';
import 'config.dart';
import 'modelos.dart';
import 'navegacao.dart';

/// Login guardado (equipe: só na memória, some ao fechar o app; cliente: fica salvo no aparelho).
class Sessao {
  String access, refresh, uid, email, role;
  int exp;
  bool persistent;
  Sessao({
    required this.access,
    required this.refresh,
    required this.exp,
    required this.uid,
    required this.email,
    required this.persistent,
    this.role = 'cliente',
  });
  factory Sessao.fromJson(Map<String, dynamic> j) => Sessao(
    access: j['access'] as String,
    refresh: j['refresh'] as String,
    exp: (j['exp'] as num).toInt(),
    uid: j['uid'] as String,
    email: (j['email'] ?? '') as String,
    persistent: j['persistent'] == true,
    role: (j['role'] ?? 'cliente') as String,
  );
  Map<String, Object?> toJson() => {
    'access': access,
    'refresh': refresh,
    'exp': exp,
    'uid': uid,
    'email': email,
    'persistent': persistent,
    'role': role,
  };
}

/// Horário ocupado por outro cliente (só unidade, dia e hora — sem dados de pessoas).
class Ocupado {
  final String unit, date, time;
  const Ocupado(this.unit, this.date, this.time);
  Map<String, String> toJson() => {'unit': unit, 'date': date, 'time': time};
}

class EstadoSupabase {
  // não é final só para os testes poderem desligar a nuvem
  bool on = supabaseUrl != '' && supabaseKey != '';
  Sessao? ses;
  Map<String, Map<String, String>> snap = {};
  List<Ocupado> taken = [];
  bool busy = false, again = false, pulling = false, warned = false;
  Object? err;
}

final SB = EstadoSupabase(); // ignore: non_constant_identifier_names

/// Cliente HTTP usado para falar com o Supabase (os testes trocam por um simulado).
http.Client sbHttp = http.Client();

const _sbSes = 'carwash.sb.ses', _sbSnap = 'carwash.sb.snap', _sbUid = 'carwash.sb.uid';
const sbTables = ['profiles', 'vehicles', 'bookings', 'booking_log', 'holds', 'requests'];
const _sbDeletable = ['vehicles', 'holds'];
Sessao? _sesMemoria; // sessão da equipe (como o sessionStorage da versão web)

String? _iso(int? t) => t == null ? null : DateTime.fromMillisecondsSinceEpoch(t, isUtc: true).toIso8601String();
int? _ms(Object? s) => s == null || s == '' ? null : DateTime.tryParse(s.toString())?.millisecondsSinceEpoch;
Object? _nul(Object? v) => v == '' ? null : v;
String _hm(Object? t) {
  final s = (t ?? '').toString();
  return s.length > 5 ? s.substring(0, 5) : s;
}

String sbLogId(Agendamento b, Registro e) => '${b.id}-${e.at}-${e.st}';
bool sbIsStaff() => SB.ses != null && (SB.ses!.role == 'colaborador' || SB.ses!.role == 'admin');
String sbEmailStaff(String n) => '${n == 'admin' ? 'admin' : n.toLowerCase()}@$staffDomain';

/* Tradução entre o formato do app (D) e as colunas do banco. to: app → banco; from: banco → app. */
Map<String, Object?> _profTo(Usuario u) => {
  'id': u.id,
  'email': u.email,
  'name': u.name,
  'social_name': _nul(u.socialName),
  'use_social': u.useSocial,
  'phone': _nul(u.phone),
  'terms_at': _iso(u.termsAt),
  'terms_v': _nul(u.termsV),
  'created_at': _iso(u.createdAt),
};
Usuario _profFrom(Map<String, dynamic> r) => Usuario(
  id: r['id'] as String,
  email: (r['email'] ?? '') as String,
  name: (r['name'] ?? '') as String,
  socialName: (r['social_name'] ?? '') as String,
  useSocial: r['use_social'] == true,
  phone: (r['phone'] ?? '') as String,
  termsAt: _ms(r['terms_at']),
  termsV: r['terms_v'] as String?,
  createdAt: _ms(r['created_at']),
  role: r['role'] as String?,
);
Map<String, Object?> _vehTo(Veiculo v) => {
  'id': v.id,
  'user_id': v.userId,
  'category': v.cat,
  'subtype': v.sub,
  'model': v.model,
  'color': v.color,
  'plate': v.plate,
};
Veiculo _vehFrom(Map<String, dynamic> r) => Veiculo(
  id: r['id'] as String,
  userId: r['user_id'] as String,
  cat: r['category'] as String,
  sub: r['subtype'] as String,
  model: r['model'] as String,
  color: r['color'] as String,
  plate: r['plate'] as String,
);
Map<String, Object?> _bkTo(Agendamento b) => {
  'id': b.id,
  'code': b.code,
  'user_id': b.userId,
  'vehicle_id': b.vehicleId,
  'service_id': b.serviceId,
  'unit_id': b.unit,
  'price': b.price,
  'date': b.date,
  'time': b.time,
  'note': _nul(b.obs),
  'preferred_staff': _nul(b.pref),
  'status': b.status,
  'staff': _nul(b.staff),
  'problem': _nul(b.problem),
  'arrived_at': _iso(b.arrivedAt),
  'pay': b.pay,
  'paid': b.paid,
  'paid_at': _iso(b.paidAt),
  'pix_txid': _nul(b.pixTxid),
  'card_brand': _nul(b.cardBrand),
  'card_last4': _nul(b.cardLast4),
  'created_at': _iso(b.createdAt),
};
Agendamento _bkFrom(Map<String, dynamic> r) => Agendamento(
  id: r['id'] as String,
  code: r['code'] as String,
  userId: r['user_id'] as String,
  vehicleId: r['vehicle_id'] as String,
  serviceId: r['service_id'] as String,
  unit: r['unit_id'] as String,
  price: num.parse(r['price'].toString()).toDouble(),
  date: r['date'] as String,
  time: _hm(r['time']),
  obs: (r['note'] ?? '') as String,
  pref: (r['preferred_staff'] ?? '') as String,
  status: r['status'] as String,
  staff: _strN(r['staff']),
  problem: _strN(r['problem']),
  arrivedAt: _ms(r['arrived_at']),
  pay: r['pay'] as String,
  paid: r['paid'] == true,
  paidAt: _ms(r['paid_at']),
  pixTxid: _strN(r['pix_txid']),
  cardBrand: _strN(r['card_brand']),
  cardLast4: _strN(r['card_last4']),
  createdAt: _ms(r['created_at']),
);
String? _strN(Object? v) => v == null || v == '' ? null : v.toString();
Map<String, Object?> _holdTo(Reserva h) => {
  'id': h.id,
  'user_id': h.userId,
  'unit_id': h.unit,
  'date': h.date,
  'time': h.time,
  'expires_at': _iso(h.exp),
};
Reserva _holdFrom(Map<String, dynamic> r) => Reserva(
  id: r['id'] as String,
  userId: r['user_id'] as String,
  unit: r['unit_id'] as String,
  date: r['date'] as String,
  time: _hm(r['time']),
  exp: _ms(r['expires_at']) ?? 0,
);
Map<String, Object?> _reqTo(Solicitacao q) => {
  'id': q.id,
  'booking_id': _nul(q.bookingId),
  'user_id': q.userId,
  'type': q.type,
  'text': _nul(q.text),
  'status': q.status,
  'created_at': _iso(q.at),
};
Solicitacao _reqFrom(Map<String, dynamic> r) => Solicitacao(
  id: r['id'] as String,
  bookingId: r['booking_id'] as String?,
  userId: r['user_id'] as String,
  type: r['type'] as String,
  text: (r['text'] ?? '') as String,
  status: r['status'] as String,
  at: _ms(r['created_at']) ?? 0,
);

/// O histórico (log) de cada agendamento vai para a tabela booking_log.
Map<String, Object?> sbLogTo(Agendamento b, Registro e) => {
  'id': sbLogId(b, e),
  'booking_id': b.id,
  'status': e.st,
  'at': _iso(e.at),
  'by': e.by.isEmpty ? 'Sistema' : e.by,
  'note': _nul(e.note),
};
Registro _logFrom(Map<String, dynamic> r) =>
    Registro(st: r['status'] as String, at: _ms(r['at']) ?? 0, by: (r['by'] ?? '') as String, note: (r['note'] ?? '') as String);

/// Linhas de uma tabela do jeito que vão para o servidor (id → linha).
Iterable<(String, Map<String, Object?>, String)> _linhas(String t) sync* {
  switch (t) {
    case 'profiles':
      for (final u in D.users) {
        yield (u.id, _profTo(u), u.id);
      }
    case 'vehicles':
      for (final v in D.vehicles) {
        yield (v.id, _vehTo(v), v.userId);
      }
    case 'bookings':
      for (final b in D.bookings) {
        yield (b.id, _bkTo(b), b.userId);
      }
    case 'holds':
      for (final h in D.holds) {
        yield (h.id, _holdTo(h), h.userId);
      }
    case 'requests':
      for (final q in D.requests) {
        yield (q.id, _reqTo(q), q.userId);
      }
  }
}

/* ============ sessão (login) ============ */
void sbLoadSes() {
  SB.ses = _sesMemoria;
  if (SB.ses == null) {
    try {
      final r = prefs.getString(_sbSes);
      SB.ses = r == null ? null : Sessao.fromJson(Map<String, dynamic>.from(jsonDecode(r) as Map));
    } catch (_) {
      SB.ses = null;
    }
  }
  try {
    final r = prefs.getString(_sbSnap);
    final j = r == null ? <String, dynamic>{} : Map<String, dynamic>.from(jsonDecode(r) as Map);
    SB.snap = {for (final t in sbTables) t: Map<String, String>.from((j[t] as Map?) ?? {})};
  } catch (_) {
    SB.snap = {for (final t in sbTables) t: <String, String>{}};
  }
}

/// Cliente fica salvo no aparelho (continua logado); equipe só na memória. Um não apaga o outro.
void sbStoreSes(Sessao? ses) {
  final old = SB.ses;
  SB.ses = ses;
  if (ses != null) {
    if (ses.persistent) {
      prefs.setString(_sbSes, jsonEncode(ses.toJson()));
    } else {
      _sesMemoria = ses;
    }
  } else if (old != null) {
    if (old.persistent) {
      prefs.remove(_sbSes);
    } else {
      _sesMemoria = null;
    }
  }
}

void _saveSnap() => prefs.setString(_sbSnap, jsonEncode(SB.snap));

void sbReset() {
  SB.snap = {for (final t in sbTables) t: <String, String>{}};
  SB.taken = [];
  D = Banco();
  saveLocal();
  _saveSnap();
}

class _ErroSb implements Exception {
  final String msg, code;
  final int? status;
  _ErroSb(this.msg, {this.status, this.code = ''});
  @override
  String toString() => msg;
}

Future<Map<String, dynamic>> _auth(String path, Map<String, Object?> body) async {
  final http.Response r;
  try {
    r = await sbHttp.post(
      Uri.parse('$supabaseUrl/auth/v1/$path'),
      headers: {'apikey': supabaseKey, 'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
  } catch (e) {
    throw _ErroSb('sem conexão');
  }
  Map<String, dynamic> j = {};
  try {
    j = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
  } catch (_) {}
  if (r.statusCode < 200 || r.statusCode >= 300) {
    throw _ErroSb(
      (j['error_description'] ?? j['msg'] ?? j['message'] ?? 'erro').toString(),
      status: r.statusCode,
      code: (j['error_code'] ?? j['code'] ?? j['error'] ?? '').toString(),
    );
  }
  return j;
}

Sessao _makeSes(Map<String, dynamic> j, bool persistent) {
  final user = Map<String, dynamic>.from(j['user'] as Map);
  return Sessao(
    access: j['access_token'] as String,
    refresh: j['refresh_token'] as String,
    exp: DateTime.now().millisecondsSinceEpoch + ((j['expires_in'] as num?) ?? 3600).toInt() * 1000,
    uid: user['id'] as String,
    email: (user['email'] ?? '') as String,
    persistent: persistent,
  );
}

Future<void> _refresh() async {
  final old = SB.ses;
  if (old == null || old.refresh.isEmpty) throw _ErroSb('sem sessão');
  final j = await _auth('token?grant_type=refresh_token', {'refresh_token': old.refresh});
  sbStoreSes(_makeSes(j, old.persistent)..role = old.role);
}

/// Chamada ao banco (PostgREST). Renova o login sozinho quando vence.
Future<Object?> sbRest(String method, String path, [Object? body, bool rpc = false]) async {
  if (SB.ses == null) throw _ErroSb('sem sessão');
  if (SB.ses!.exp - DateTime.now().millisecondsSinceEpoch < 30000) await _refresh();
  Future<http.Response> envia() {
    final req = http.Request(method, Uri.parse('$supabaseUrl/rest/v1/$path'));
    req.headers.addAll({
      'apikey': supabaseKey,
      'Authorization': 'Bearer ${SB.ses!.access}',
      'Content-Type': 'application/json',
      if (!(method == 'GET' || rpc)) 'Prefer': 'return=minimal',
    });
    if (body != null) req.body = jsonEncode(body);
    return sbHttp.send(req).then(http.Response.fromStream);
  }

  http.Response r;
  try {
    r = await envia();
    if (r.statusCode == 401) {
      await _refresh();
      r = await envia();
    }
  } on _ErroSb {
    rethrow;
  } catch (e) {
    throw _ErroSb('sem conexão');
  }
  if (r.statusCode < 200 || r.statusCode >= 300) {
    Map<String, dynamic> j = {};
    try {
      j = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
    } catch (_) {}
    throw _ErroSb((j['message'] ?? 'erro ${r.statusCode}').toString(), status: r.statusCode, code: (j['code'] ?? '').toString());
  }
  if (method == 'GET' || rpc) return jsonDecode(utf8.decode(r.bodyBytes));
  return null;
}

/// Texto para o usuário conforme o erro: não chama de "sem conexão" o que é outro problema.
String sbMsg(Object e) {
  if (e is! _ErroSb) return 'Sem conexão com o servidor. Tente de novo.';
  if (e.code == 'email_not_confirmed') {
    return 'Seu e-mail ainda não foi confirmado. Abra a mensagem de confirmação ou peça ao administrador para liberar a conta.';
  }
  if (e.code == 'invalid_credentials' || e.status == 400 || e.status == 401) return 'E-mail ou senha incorretos.';
  if (e.code == 'over_email_send_rate_limit') {
    return 'O limite de e-mails de cadastro foi atingido. Espere alguns minutos e tente de novo.';
  }
  if (e.status == 429) return 'Muitas tentativas seguidas. Espere alguns minutos e tente de novo.';
  if (e.status != null) {
    return 'O servidor respondeu com erro ${e.status}${e.code.isNotEmpty ? ' (${e.code})' : ''}. Tente de novo em instantes.';
  }
  return 'Sem conexão com o servidor. Tente de novo.';
}

class ResultadoSb {
  final bool ok;
  final String msg, code;
  final Sessao? ses;
  const ResultadoSb.ok(this.ses) : ok = true, msg = '', code = '';
  const ResultadoSb.erro(this.msg, {this.code = ''}) : ok = false, ses = null;
}

/// Entra com e-mail e senha. persistent: clientes ficam logados; equipe só até fechar o app.
Future<ResultadoSb> sbLogin(String email, String pw, bool persistent) async {
  try {
    final j = await _auth('token?grant_type=password', {'email': email, 'password': pw});
    return await _start(_makeSes(j, persistent));
  } catch (e) {
    return ResultadoSb.erro(sbMsg(e));
  }
}

Future<ResultadoSb> sbRegister(String email, String pw, Map<String, Object?> meta) async {
  try {
    final j = await _auth('signup', {'email': email, 'password': pw, 'data': meta});
    if (j['access_token'] == null) {
      return const ResultadoSb.erro('Enviamos um e-mail para confirmar o cadastro. Abra a mensagem, confirme e depois entre.');
    }
    return await _start(_makeSes(j, true));
  } catch (e) {
    if (e is _ErroSb && e.code == 'user_already_exists') {
      return const ResultadoSb.erro('Este e-mail já está cadastrado. Tente entrar.', code: 'exists');
    }
    return ResultadoSb.erro(sbMsg(e));
  }
}

Future<ResultadoSb> _start(Sessao ses) async {
  final last = prefs.getString(_sbUid) ?? '';
  sbStoreSes(ses);
  if (last != ses.uid) sbReset(); // outra pessoa neste aparelho: começa limpo
  prefs.setString(_sbUid, ses.uid);
  try {
    final me = await sbRest('GET', 'profiles?select=role&id=eq.${ses.uid}') as List;
    ses.role = (me.isNotEmpty ? (me.first as Map)['role'] as String? : null) ?? 'cliente';
    sbStoreSes(ses);
    await sbPull(true);
    if (SB.err != null) throw SB.err!;
  } catch (e) {
    sbStoreSes(null);
    final m = sbMsg(e);
    return ResultadoSb.erro(m == 'E-mail ou senha incorretos.' ? 'Não foi possível carregar seus dados. Tente de novo.' : m);
  }
  return ResultadoSb.ok(ses);
}

/// Sai: envia o que faltava, esquece o login e limpa os dados que estavam em cache.
Future<void> sbEnd() async {
  try {
    await sbPushNow();
  } catch (_) {}
  final t = SB.ses?.access;
  if (t != null) {
    sbHttp.post(Uri.parse('$supabaseUrl/auth/v1/logout'), headers: {'apikey': supabaseKey, 'Authorization': 'Bearer $t'}).ignore();
  }
  sbStoreSes(null);
  sbReset();
  prefs.remove(_sbUid);
  sbLoadSes(); // se havia outro login guardado (ex.: cliente), volta para ele
  if (SB.ses != null) {
    sbPull(true).then((mudou) {
      if (mudou) render();
    });
  }
}

/* ============ servidor → app ============ */
/// Traz os dados do servidor. O servidor vence, menos nas linhas que mudaram aqui e ainda não foram enviadas.
/// Devolve true se algo mudou (para a tela se redesenhar).
Future<bool> sbPull([bool force = false]) async {
  if (!SB.on || SB.ses == null || SB.pulling || (SB.busy && !force)) return false;
  SB.pulling = true;
  SB.err = null;
  try {
    final staff = sbIsStaff(), uid = SB.ses!.uid;
    final before = jsonEncode([D.toJson(), SB.taken.map((e) => e.toJson()).toList()]);
    final res = await Future.wait([
      sbRest('GET', 'profiles?select=*'),
      sbRest('GET', 'vehicles?select=*'),
      sbRest('GET', 'bookings?select=*&order=created_at'),
      sbRest('GET', 'booking_log?select=*&order=at'),
      sbRest('GET', 'holds?select=*'),
      sbRest('GET', 'requests?select=*&order=created_at'),
      staff ? Future<Object?>.value(<Object?>[]) : sbRest('POST', 'rpc/taken_slots', {}, true),
    ]);
    List<Map<String, dynamic>> l(int i) => (res[i] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final prof = l(0).where((r) => r['role'] == 'cliente').toList(), veh = l(1), bk = l(2), lg = l(3), hd = l(4), rq = l(5);
    final prev = SB.snap;
    final snap = {for (final t in sbTables) t: <String, String>{}};

    // regra de mesclagem, igual para todas as tabelas
    List<T> mescla<T>(
      String t,
      List<Map<String, dynamic>> rows,
      List<T> atual,
      String Function(T) id,
      Map<String, Object?> Function(T) to,
      T Function(Map<String, dynamic>) from,
      String Function(T) dono,
      T Function(T local, T srv) junta,
    ) {
      final local = {for (final x in atual) id(x): x};
      final out = <T>[];
      for (final r in rows) {
        final m = from(r), mid = id(m), lo = local.remove(mid), was = prev[t]![mid];
        final dirty = lo != null && was != null && jsonEncode(to(lo)) != was;
        if (dirty) {
          snap[t]![mid] = was; // mudança local ainda não enviada: continua pendente
          out.add(lo);
        } else {
          snap[t]![mid] = jsonEncode(to(m));
          out.add(lo != null ? junta(lo, m) : m);
        }
      }
      // o que só existe aqui: fica se for do próprio usuário e nunca foi enviado
      local.forEach((k, lo) {
        if (!staff && dono(lo) == uid && prev[t]![k] == null) out.add(lo);
      });
      return out;
    }

    final users = mescla<Usuario>('profiles', prof, D.users, (x) => x.id, _profTo, _profFrom, (x) => x.id, (lo, m) => m..hash = lo.hash);
    final vehicles = mescla<Veiculo>(
      'vehicles',
      veh,
      D.vehicles,
      (x) => x.id,
      _vehTo,
      _vehFrom,
      (x) => x.userId,
      (lo, m) => m..demo = lo.demo,
    );
    final bookings = mescla<Agendamento>(
      'bookings',
      bk,
      D.bookings,
      (x) => x.id,
      _bkTo,
      _bkFrom,
      (x) => x.userId,
      (lo, m) => m..log = lo.log,
    );
    final holds = mescla<Reserva>('holds', hd, D.holds, (x) => x.id, _holdTo, _holdFrom, (x) => x.userId, (lo, m) => m);
    final requests = mescla<Solicitacao>(
      'requests',
      rq,
      D.requests,
      (x) => x.id,
      _reqTo,
      _reqFrom,
      (x) => x.userId,
      (lo, m) => m
        ..code = lo.code
        ..unit = lo.unit
        ..doneAt = lo.doneAt,
    );

    // histórico de cada agendamento (tabela booking_log)
    final byB = <String, List<Registro>>{};
    for (final r in lg) {
      (byB[r['booking_id'] as String] ??= []).add(_logFrom(r));
    }
    for (final b in bookings) {
      final srv = byB[b.id] ?? [];
      final ids = srv.map((e) => sbLogId(b, e)).toSet();
      final pending = b.log.where((e) => !ids.contains(sbLogId(b, e)) && prev['booking_log']![sbLogId(b, e)] == null);
      for (final e in srv) {
        snap['booking_log']![sbLogId(b, e)] = jsonEncode(sbLogTo(b, e));
      }
      b.log = [...srv, ...pending]..sort((x, y) => x.at.compareTo(y.at));
    }
    // o servidor não guarda o código e a unidade das solicitações: vêm do agendamento
    for (final q in requests) {
      final b = achar(bookings, (x) => x.id == q.bookingId);
      if (b != null) {
        q.code = b.code;
        q.unit = b.unit;
      }
    }
    SB.snap = snap;
    D = Banco(users: users, vehicles: vehicles, bookings: bookings, holds: holds, requests: requests, cards: D.cards);
    SB.taken = (res[6] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .map((r) => Ocupado(r['unit_id'] as String, r['date'] as String, _hm(r['time'])))
        .toList();
    saveLocal();
    _saveSnap();
    return jsonEncode([D.toJson(), SB.taken.map((e) => e.toJson()).toList()]) != before;
  } catch (e) {
    SB.err = e;
    return false;
  } finally {
    SB.pulling = false;
  }
}

/* ============ app → servidor ============ */
List<(String, Map<String, Object?>)> _localRows(String t) {
  final uid = SB.ses!.uid, staff = sbIsStaff();
  if (t == 'booking_log') {
    return [
      for (final b in D.bookings.where((b) => staff || b.userId == uid))
        for (final e in b.log) (sbLogId(b, e), sbLogTo(b, e)),
    ];
  }
  return [
    for (final (id, row, dono) in _linhas(t))
      if (staff || dono == uid) (id, row),
  ];
}

Future<void> sbPushNow() async {
  if (!SB.on || SB.ses == null) return;
  if (SB.busy) {
    SB.again = true;
    return;
  }
  SB.busy = true;
  final staff = sbIsStaff();
  try {
    for (final t in sbTables) {
      final rows = _localRows(t), snap = SB.snap[t]!;
      for (final (id, row) in rows) {
        final js = jsonEncode(row);
        if (snap[id] == js) continue;
        try {
          if (snap[id] != null) {
            final rest = Map<String, Object?>.from(row)..remove('id');
            if (t != 'booking_log') await sbRest('PATCH', '$t?id=eq.${Uri.encodeComponent(id)}', rest);
          } else if (!staff || t == 'booking_log') {
            if (t != 'profiles') await sbRest('POST', t, row);
          }
          snap[id] = js;
        } on _ErroSb catch (e) {
          if (t == 'bookings' && e.status == 409) {
            _dropBooking(id); // outra pessoa pegou o horário primeiro
            continue;
          }
          rethrow;
        }
      }
      if (_sbDeletable.contains(t) && !staff) {
        final ids = rows.map((r) => r.$1).toSet();
        for (final id in snap.keys.toList()) {
          if (!ids.contains(id)) {
            await sbRest('DELETE', '$t?id=eq.${Uri.encodeComponent(id)}');
            snap.remove(id);
          }
        }
      }
    }
    _saveSnap();
    SB.warned = false;
  } catch (e) {
    if (!SB.warned) {
      SB.warned = true;
      toast(
        e is _ErroSb && e.status != null
            ? 'O servidor não aceitou uma alteração. Atualize a página e tente de novo.'
            : 'Sem conexão com o servidor. Seus dados serão enviados quando voltar.',
      );
    }
  } finally {
    SB.busy = false;
    if (SB.again) {
      SB.again = false;
      sbSchedule();
    }
  }
}

void _dropBooking(String id) {
  D.bookings.removeWhere((b) => b.id == id);
  saveLocal();
  if (S.lastId == id) S.lastId = null;
  toast('Esse horário acabou de ser ocupado por outra pessoa. Escolha outro.');
  if (['confirm', 'pix', 'card'].contains(S.screen)) {
    S.draft.time = null;
    go('time');
  } else {
    render();
  }
}

Timer? _sbTimer;
void sbSchedule() {
  if (!SB.on || SB.ses == null) return;
  _sbTimer?.cancel();
  _sbTimer = Timer(const Duration(milliseconds: 300), sbPushNow);
}

/// A cada 10 s: envia o pendente e traz as novidades (as telas se atualizam sozinhas).
void sbInit() {
  sbLoadSes();
  if (!SB.on) return;
  Future<void> tick() async {
    if (SB.ses == null || !appVisivel) return;
    await sbPushNow();
    if (await sbPull()) render();
  }

  if (SB.ses != null) tick();
  Timer.periodic(const Duration(seconds: 10), (_) => tick());
}
