import 'package:carwash/core/config.dart';
import 'package:carwash/core/format.dart';
import 'package:carwash/data/auth_service.dart';
import 'package:carwash/data/models.dart';
import 'package:carwash/data/repository.dart';
import 'package:carwash/data/status_rules.dart';

/// "Banco" em memória que imita o que o Supabase faz de verdade (docs/banco-de-dados.sql):
/// horário único por unidade, cliente só vê o que é dele, cancelar só enquanto "Aguardando".
class FakeBackend {
  FakeBackend() {
    users['ana@gmail.com'] = (password: 'Senha@123', profile: const Profile(id: 'u-ana', email: 'ana@gmail.com', name: 'Ana Souza', phone: '(11) 91234-5678'));
    users['bia@gmail.com'] = (password: 'Senha@123', profile: const Profile(id: 'u-bia', email: 'bia@gmail.com', name: 'Bia Lima', phone: '(11) 98888-7777'));
    users[AppConfig.staffEmail('Eziel')] = (password: 'Ez1el!', profile: Profile(id: 'u-eziel', email: AppConfig.staffEmail('Eziel'), name: 'Eziel', role: 'colaborador'));
    users[AppConfig.adminEmail] = (password: 'Adm1n!', profile: const Profile(id: 'u-admin', email: AppConfig.adminEmail, name: 'Admin', role: 'admin'));
  }

  final users = <String, ({String password, Profile profile})>{};
  String? me;
  final units = const [
    UnitInfo(id: 'FMU Liberdade', address: 'Av. da Liberdade, 899 — Liberdade', lat: -23.56, lng: -46.63),
    UnitInfo(id: 'FMU Morumbi', address: 'Av. Morumbi, 501 — Morumbi'),
  ];
  final services = const [
    ServiceItem(id: 'express', group: 'Lavagens', name: 'Lavagem Externa Rápida', price: 80, description: 'Lavagem externa rápida com secagem'),
    ServiceItem(id: 'completa', group: 'Lavagens', name: 'Completa c/ Cera', price: 220),
    ServiceItem(id: 'couro', group: 'Estética e cuidados', name: 'Hidratação de Couro', price: 180, onlyCategory: 'Carro'),
  ];
  final vehicles = <Vehicle>[];
  final bookings = <Booking>[];
  final holds = <({String userId, String unitId, String date, String time, DateTime exp})>[];
  final requests = <ClientRequest>[];
  int _n = 0;

  Profile? get profile => me == null ? null : users.values.firstWhere((u) => u.profile.id == me).profile;
  bool get staff => profile?.isStaff ?? false;
  String nextId() => 'id${_n++}';
}

class FakeAuth implements AuthService {
  FakeAuth(this.db);
  final FakeBackend db;
  bool failNext = false;

  @override
  Future<Profile?> restore() async => db.profile;

  @override
  Future<Profile> signIn(String email, String password) async {
    final u = db.users[email.trim().toLowerCase()];
    if (u == null || u.password != password) throw AppFailure('E-mail ou senha incorretos.');
    db.me = u.profile.id;
    return u.profile;
  }

  @override
  Future<Profile> signUp({
    required String email,
    required String password,
    required String name,
    String socialName = '',
    bool useSocial = false,
    required String phone,
  }) async {
    final e = email.trim().toLowerCase();
    if (db.users.containsKey(e)) throw AppFailure('Este e-mail já está cadastrado. Tente entrar.');
    final p = Profile(id: db.nextId(), email: e, name: name, socialName: socialName, useSocial: useSocial, phone: phone);
    db.users[e] = (password: password, profile: p);
    db.me = p.id;
    return p;
  }

  @override
  Future<void> signOut() async => db.me = null;
}

class FakeRepo implements CarwashRepository {
  FakeRepo(this.db);
  final FakeBackend db;

  /// Faz a próxima criação de agendamento falhar como se outra pessoa tivesse pegado o horário.
  bool raceNext = false;

  @override
  Future<List<UnitInfo>> units() async => db.units;
  @override
  Future<List<ServiceItem>> services() async => db.services;

  @override
  Future<List<Vehicle>> vehicles() async => db.vehicles.where((v) => db.staff || v.userId == db.me).toList();

  @override
  Future<void> addVehicle(Vehicle v) async {
    if (db.vehicles.any((x) => x.plate == v.plate)) throw AppFailure('Esta placa já está cadastrada.');
    db.vehicles.add(v);
  }

  @override
  Future<void> deleteVehicle(String id) async {
    if (db.bookings.any((b) => b.vehicleId == id)) throw AppFailure('Um veículo com agendamentos não pode ser removido.');
    db.vehicles.removeWhere((v) => v.id == id);
  }

  @override
  Future<List<Booking>> bookings() async => db.bookings.where((b) => db.staff || b.userId == db.me).toList().reversed.toList();

  @override
  Future<List<TakenSlot>> takenSlots() async => [
        for (final b in db.bookings.where((b) => !b.canceled)) TakenSlot(b.unitId, b.date, b.time),
        for (final h in db.holds.where((h) => h.exp.isAfter(DateTime.now()) && h.userId != db.me)) TakenSlot(h.unitId, h.date, h.time),
      ];

  @override
  Future<void> placeHold({required String userId, required String unitId, required String date, required String time}) async {
    db.holds.removeWhere((h) => h.userId == userId);
    db.holds.add((userId: userId, unitId: unitId, date: date, time: time, exp: DateTime.now().add(const Duration(minutes: AppConfig.holdMinutes))));
  }

  @override
  Future<void> releaseHolds(String userId) async => db.holds.removeWhere((h) => h.userId == userId);

  bool _slotBusy(String unit, String date, String time, [String? ignore]) =>
      db.bookings.any((b) => b.id != ignore && !b.canceled && b.unitId == unit && b.date == date && b.time == time);

  @override
  Future<Booking> createBooking(NewBooking n) async {
    if (raceNext) {
      raceNext = false;
      // a outra pessoa gravou primeiro
      db.bookings.add(_make(n, userId: 'u-outra', code: 'CW-OUTRA'));
    }
    if (_slotBusy(n.unitId, n.date, n.time)) throw SlotTakenException();
    final b = _make(n, userId: n.userId, code: 'CW-T${(db.bookings.length + 1).toString().padLeft(4, '0')}');
    db.bookings.add(b);
    db.holds.removeWhere((h) => h.userId == n.userId);
    return b;
  }

  Booking _make(NewBooking n, {required String userId, required String code}) => Booking(
        id: db.nextId(),
        code: code,
        userId: userId,
        vehicleId: n.vehicleId,
        serviceId: n.serviceId,
        unitId: n.unitId,
        price: n.price,
        date: n.date,
        time: n.time,
        status: Status.waiting,
        pay: n.pay,
        paid: n.paid,
        paidAt: n.paid ? DateTime.now() : null,
        note: n.note,
        preferredStaff: n.preferredStaff,
        pixTxid: n.pixTxid,
        createdAt: DateTime.now(),
        log: [LogEntry(status: Status.waiting, at: DateTime.now(), by: 'Sistema', note: 'Agendamento confirmado')],
      );

  void _replace(Booking b) => db.bookings[db.bookings.indexWhere((x) => x.id == b.id)] = b;
  Booking _cur(Booking b) => db.bookings.firstWhere((x) => x.id == b.id);

  @override
  Future<void> cancelBooking(Booking b) async {
    final cur = _cur(b);
    if (cur.status != Status.waiting) throw AppFailure('Não é mais possível cancelar: a lavagem já começou.');
    _replace(cur.copyWith(status: Status.canceled, log: [...cur.log, LogEntry(status: Status.canceled, at: DateTime.now(), by: 'Cliente', note: 'Cancelado pelo cliente')]));
    if (cur.paid && cur.pay == Pay.pix) {
      await addRequest(userId: cur.userId, bookingId: cur.id, type: 'Estorno', text: 'Pedido de estorno do Pix da lavagem ${cur.code}.');
    }
  }

  @override
  Future<void> reschedule(Booking b, {required String unitId, required String date, required String time}) async {
    if (_slotBusy(unitId, date, time, b.id)) throw SlotTakenException();
    final cur = _cur(b);
    _replace(cur.copyWith(unitId: unitId, date: date, time: time, log: [...cur.log, LogEntry(status: cur.status, at: DateTime.now(), by: 'Cliente', note: 'Reagendado para ${dayBr(date)} às $time em $unitId')]));
  }

  @override
  Future<void> updateStatus(Booking b, String status, {required String by, String note = ''}) async {
    final cur = _cur(b);
    final up = statusChanges(cur, status, by: by, note: note);
    _replace(cur.copyWith(
      status: status,
      staff: up['staff'] as String?,
      problem: up['problem'] as String?,
      paid: up.containsKey('paid') ? up['paid'] as bool : null,
      log: [...cur.log, LogEntry(status: status, at: DateTime.now(), by: by, note: note)],
    ));
  }

  @override
  Future<void> confirmPix(Booking b, {required String by}) async {
    final cur = _cur(b);
    _replace(cur.copyWith(paid: true, paidAt: DateTime.now(), log: [...cur.log, LogEntry(status: cur.status, at: DateTime.now(), by: by, note: 'Pagamento Pix confirmado')]));
  }

  @override
  Future<List<Profile>> clients() async => db.users.values.map((u) => u.profile).where((p) => !p.isStaff).toList();

  @override
  Future<void> addRequest({required String userId, String? bookingId, required String type, required String text}) async =>
      db.requests.add(ClientRequest(id: db.nextId(), userId: userId, bookingId: bookingId, type: type, text: text, status: 'Em análise', createdAt: DateTime.now()));

  @override
  Future<List<ClientRequest>> requests() async => db.requests.toList();
}
