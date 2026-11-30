import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/config.dart';
import '../core/format.dart';
import 'models.dart';
import 'repository.dart';
import 'status_rules.dart';

/// Versão que fala com o Supabase. As regras de acesso (RLS) e o índice único de horário ficam no banco
/// (docs/banco-de-dados.sql), então mesmo um app alterado não consegue ver dados de outras pessoas.
class SupabaseRepository implements CarwashRepository {
  SupabaseRepository(this._db);
  final SupabaseClient _db;
  final _rnd = Random.secure();
  static const _uuid = Uuid();

  List<Map<String, dynamic>> _rows(Object? data) => (data as List).cast<Map<String, dynamic>>();

  @override
  Future<List<UnitInfo>> units() async =>
      _rows(await _db.from('units').select().order('id')).map(UnitInfo.fromRow).toList();

  @override
  Future<List<ServiceItem>> services() async {
    final list = _rows(await _db.from('services').select()).map(ServiceItem.fromRow).toList();
    // "Lavagens" primeiro, depois o resto; do mais barato ao mais caro
    list.sort((a, b) {
      final g = (a.group == 'Lavagens' ? 0 : 1).compareTo(b.group == 'Lavagens' ? 0 : 1);
      return g != 0 ? g : a.price.compareTo(b.price);
    });
    return list;
  }

  @override
  Future<List<Vehicle>> vehicles() async =>
      _rows(await _db.from('vehicles').select().order('model')).map(Vehicle.fromRow).toList();

  @override
  Future<void> addVehicle(Vehicle v) async {
    try {
      await _db.from('vehicles').insert(v.toRow());
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw AppFailure('Esta placa já está cadastrada.');
      rethrow;
    }
  }

  @override
  Future<void> deleteVehicle(String id) async {
    try {
      await _db.from('vehicles').delete().eq('id', id);
    } on PostgrestException catch (e) {
      if (e.code == '23503') throw AppFailure('Um veículo com agendamentos não pode ser removido.');
      rethrow;
    }
  }

  @override
  Future<List<Booking>> bookings() async {
    final rows = _rows(await _db.from('bookings').select().order('created_at', ascending: false));
    final logs = <String, List<LogEntry>>{};
    for (final r in _rows(await _db.from('booking_log').select().order('at'))) {
      (logs[r['booking_id'] as String] ??= []).add(LogEntry.fromRow(r));
    }
    return rows.map((r) => Booking.fromRow(r, logs[r['id']] ?? const [])).toList();
  }

  @override
  Future<List<TakenSlot>> takenSlots() async =>
      _rows(await _db.rpc('taken_slots')).map(TakenSlot.fromRow).toList();

  @override
  Future<void> placeHold({
    required String userId,
    required String unitId,
    required String date,
    required String time,
  }) async {
    await releaseHolds(userId);
    await _db.from('holds').insert({
      'id': _uuid.v4(),
      'user_id': userId,
      'unit_id': unitId,
      'date': date,
      'time': time,
      'expires_at': DateTime.now().add(const Duration(minutes: AppConfig.holdMinutes)).toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> releaseHolds(String userId) async => _db.from('holds').delete().eq('user_id', userId);

  Future<void> _log(String bookingId, LogEntry e) => _db.from('booking_log').insert({
        'id': e.idFor(bookingId),
        'booking_id': bookingId,
        'status': e.status,
        'at': e.at.toUtc().toIso8601String(),
        'by': e.by,
        'note': e.note.isEmpty ? null : e.note,
      });

  @override
  Future<Booking> createBooking(NewBooking n) async {
    final now = DateTime.now();
    for (var tries = 0; tries < 5; tries++) {
      final id = _uuid.v4();
      final code = newBookingCode(_rnd.nextInt);
      try {
        final row = await _db.from('bookings').insert({
          'id': id,
          'code': code,
          'user_id': n.userId,
          'vehicle_id': n.vehicleId,
          'service_id': n.serviceId,
          'unit_id': n.unitId,
          'price': n.price,
          'date': n.date,
          'time': n.time,
          'note': n.note.isEmpty ? null : n.note,
          'preferred_staff': n.preferredStaff.isEmpty ? null : n.preferredStaff,
          'status': Status.waiting,
          'pay': n.pay,
          'paid': n.paid,
          'paid_at': n.paid ? now.toUtc().toIso8601String() : null,
          'pix_txid': n.pixTxid,
        }).select().single();
        final entry = LogEntry(status: Status.waiting, at: now, by: 'Sistema', note: 'Agendamento confirmado');
        await _log(id, entry);
        await releaseHolds(n.userId);
        return Booking.fromRow(row, [entry]);
      } on PostgrestException catch (e) {
        if (e.code != '23505') rethrow;
        final msg = '${e.message} ${e.details}';
        if (msg.contains('bookings_slot_unico')) throw SlotTakenException();
        // código repetido (raro): tenta de novo com outro
      }
    }
    throw AppFailure('Não foi possível gerar o código do agendamento. Tente de novo.');
  }

  @override
  Future<void> cancelBooking(Booking b) async {
    try {
      await _db.from('bookings').update({'status': Status.canceled}).eq('id', b.id);
    } on PostgrestException catch (e) {
      if (e.message.contains('protegido')) {
        throw AppFailure('Não é mais possível cancelar: a lavagem já começou.');
      }
      rethrow;
    }
    await _log(b.id, LogEntry(status: Status.canceled, at: DateTime.now(), by: 'Cliente', note: 'Cancelado pelo cliente'));
    if (b.paid && b.pay == Pay.pix) {
      await addRequest(
        userId: b.userId,
        bookingId: b.id,
        type: 'Estorno',
        text: 'Pedido de estorno do Pix da lavagem ${b.code}.',
      );
    }
  }

  @override
  Future<void> reschedule(Booking b, {required String unitId, required String date, required String time}) async {
    try {
      await _db.from('bookings').update({'unit_id': unitId, 'date': date, 'time': time}).eq('id', b.id);
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw SlotTakenException();
      rethrow;
    }
    await _log(
      b.id,
      LogEntry(
        status: b.status,
        at: DateTime.now(),
        by: 'Cliente',
        note: 'Reagendado para ${dayBr(date)} às $time em $unitId',
      ),
    );
  }

  @override
  Future<void> updateStatus(Booking b, String status, {required String by, String note = ''}) async {
    await _db.from('bookings').update(statusChanges(b, status, by: by, note: note)).eq('id', b.id);
    await _log(b.id, LogEntry(status: status, at: DateTime.now(), by: by, note: note));
  }

  @override
  Future<void> confirmPix(Booking b, {required String by}) async {
    await _db.from('bookings').update({'paid': true, 'paid_at': DateTime.now().toUtc().toIso8601String()}).eq('id', b.id);
    await _log(b.id, LogEntry(status: b.status, at: DateTime.now(), by: by, note: 'Pagamento Pix confirmado'));
  }

  @override
  Future<List<Profile>> clients() async =>
      _rows(await _db.from('profiles').select().eq('role', 'cliente').order('name')).map(Profile.fromRow).toList();

  @override
  Future<void> addRequest({
    required String userId,
    String? bookingId,
    required String type,
    required String text,
  }) =>
      _db.from('requests').insert({
        'id': _uuid.v4(),
        'user_id': userId,
        'booking_id': bookingId,
        'type': type,
        'text': text,
        'status': 'Em análise',
      });

  @override
  Future<List<ClientRequest>> requests() async =>
      _rows(await _db.from('requests').select().order('created_at', ascending: false)).map(ClientRequest.fromRow).toList();
}
