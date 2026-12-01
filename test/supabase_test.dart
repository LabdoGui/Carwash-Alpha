// Testa a sincronização com o Supabase usando um servidor simulado (rode com: flutter test).
import 'dart:convert';

import 'package:carwash/banco_local.dart';
import 'package:carwash/banco_supabase.dart';
import 'package:carwash/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final enviados = <String>[];
  Map<String, Object?> servidor = {};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    D = Banco();
    enviados.clear();
    SB
      ..on = true
      ..busy = false
      ..pulling = false
      ..snap = {for (final t in sbTables) t: <String, String>{}}
      ..ses = Sessao(
        access: 'a',
        refresh: 'r',
        exp: DateTime.now().millisecondsSinceEpoch + 3600000,
        uid: 'u1',
        email: 'maria@gmail.com',
        persistent: true,
      );
    servidor = {
      'profiles': [
        {
          'id': 'u1',
          'email': 'maria@gmail.com',
          'name': 'Maria da Silva',
          'social_name': null,
          'use_social': false,
          'phone': '(11) 98765-4321',
          'role': 'cliente',
          'terms_at': '2026-11-30T12:00:00+00:00',
          'terms_v': '1.0',
          'created_at': '2026-11-30T12:00:00+00:00',
        },
        {'id': 'adm', 'email': 'admin@carwash.app', 'name': 'Admin', 'role': 'admin'},
      ],
      'vehicles': [
        {'id': 'v1', 'user_id': 'u1', 'category': 'Carro', 'subtype': 'Sedan', 'model': 'Corolla', 'color': 'Prata', 'plate': 'ABC1D23'},
      ],
      'bookings': [
        {
          'id': 'b1',
          'code': 'CW-ABCDE',
          'user_id': 'u1',
          'vehicle_id': 'v1',
          'service_id': 'simples',
          'unit_id': 'FMU Liberdade',
          'price': 170,
          'date': '2026-12-02',
          'time': '10:00:00',
          'note': null,
          'preferred_staff': 'Eziel',
          'status': 'Aguardando',
          'staff': null,
          'problem': null,
          'arrived_at': null,
          'pay': 'pix',
          'paid': true,
          'paid_at': '2026-12-01T12:00:00.000Z',
          'pix_txid': 'CWX',
          'card_brand': null,
          'card_last4': null,
          'created_at': '2026-12-01T12:00:00.000Z',
        },
      ],
      'booking_log': [
        {
          'id': 'b1-1796126400000-Aguardando',
          'booking_id': 'b1',
          'status': 'Aguardando',
          'at': '2026-12-01T12:00:00+00:00',
          'by': 'Sistema',
          'note': 'Agendamento confirmado',
        },
      ],
      'holds': <Object?>[],
      'requests': [
        {
          'id': 'r1',
          'booking_id': 'b1',
          'user_id': 'u1',
          'type': 'Fale conosco',
          'text': 'Oi',
          'status': 'Em análise',
          'created_at': '2026-12-01T13:00:00Z',
        },
      ],
      'rpc/taken_slots': [
        {'unit_id': 'FMU Centro', 'date': '2026-12-02', 'time': '09:00:00'},
      ],
    };
    sbHttp = MockClient((req) async {
      final caminho = req.url.path.replaceFirst('/rest/v1/', '');
      if (req.method == 'GET' || caminho.startsWith('rpc/')) {
        return http.Response(jsonEncode(servidor[caminho] ?? []), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }
      enviados.add('${req.method} $caminho${req.url.hasQuery ? '?${req.url.query}' : ''} ${req.body}');
      return http.Response('', 201);
    });
  });

  test('traz os dados do servidor para o app', () async {
    expect(await sbPull(true), isTrue);
    expect(SB.err, isNull);
    expect(D.users.map((u) => u.id), ['u1']); // só clientes
    expect(D.vehicles.single.plate, 'ABC1D23');
    final b = D.bookings.single;
    expect(b.time, '10:00');
    expect(b.price, 170);
    expect(b.pref, 'Eziel');
    expect(b.log.single.note, 'Agendamento confirmado');
    expect(D.requests.single.code, 'CW-ABCDE'); // vem do agendamento
    expect(SB.taken.single.time, '09:00');
    // nada mudou: não envia nada
    await sbPushNow();
    expect(enviados, isEmpty);
  });

  test('envia só o que mudou', () async {
    await sbPull(true);
    D.vehicles.add(Veiculo(id: 'v2', userId: 'u1', cat: 'Moto', sub: 'Custom', model: 'Meteor', color: 'Preto', plate: 'XYZ9A87'));
    D.bookings.single.obs = 'Cuidado com o tapete';
    D.bookings.single.log.add(Registro(st: 'Aguardando', at: 1796130000000, by: 'Cliente', note: 'Reagendado'));
    await sbPushNow();
    expect(enviados.where((e) => e.startsWith('POST vehicles ')), hasLength(1));
    expect(enviados.where((e) => e.startsWith('PATCH bookings?id=eq.b1') && e.contains('"note":"Cuidado com o tapete"')), hasLength(1));
    expect(enviados.where((e) => e.startsWith('POST booking_log ') && e.contains('Reagendado')), hasLength(1));
    // o perfil nunca é criado pelo app (quem cria é o cadastro no Supabase)
    expect(enviados.where((e) => e.contains('profiles')), isEmpty);
    // depois de enviar, uma nova sincronização não envia de novo
    enviados.clear();
    await sbPushNow();
    expect(enviados, isEmpty);
  });

  test('veículo apagado no app é apagado no servidor', () async {
    await sbPull(true);
    D.vehicles.clear();
    await sbPushNow();
    expect(enviados, contains(startsWith('DELETE vehicles?id=eq.v1')));
  });

  test('mudança local ainda não enviada não é desfeita pelo servidor', () async {
    await sbPull(true);
    D.bookings.single.obs = 'pendente';
    await sbPull(true);
    expect(D.bookings.single.obs, 'pendente');
  });
}
