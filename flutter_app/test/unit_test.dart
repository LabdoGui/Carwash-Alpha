import 'package:carwash/core/config.dart';
import 'package:carwash/core/format.dart';
import 'package:carwash/core/pix.dart';
import 'package:carwash/core/validators.dart';
import 'package:carwash/data/auth_service.dart';
import 'package:carwash/data/models.dart';
import 'package:carwash/data/status_rules.dart';
import 'package:carwash/features/admin/admin_stats.dart';
import 'package:flutter_test/flutter_test.dart';

Booking mk({String status = Status.waiting, String pay = Pay.local, bool paid = false, String date = '2026-11-30', double price = 100, String unit = 'FMU Liberdade', String? staff, DateTime? arrivedAt}) => Booking(
      id: 'b', code: 'CW-AAAAA', userId: 'u', vehicleId: 'v', serviceId: 's', unitId: unit, price: price, date: date, time: '09:00',
      status: status, pay: pay, paid: paid, createdAt: DateTime(2026, 11, 1), staff: staff, arrivedAt: arrivedAt,
    );

void main() {
  group('validações (mesmas regras do site)', () {
    test('e-mail só gmail/outlook', () {
      expect(validEmail('ana@gmail.com'), isTrue);
      expect(validEmail('ana@outlook.com.br'), isTrue);
      expect(validEmail('ana@yahoo.com'), isFalse);
      expect(validEmail('ana gmail.com'), isFalse);
    });
    test('senha forte exige as 5 regras', () {
      expect(strongPassword('Senha@123'), isTrue);
      expect(strongPassword('senha@123'), isFalse); // sem maiúscula
      expect(strongPassword('SENHA@123'), isFalse); // sem minúscula
      expect(strongPassword('Senha@abc'), isFalse); // sem número
      expect(strongPassword('Senha1234'), isFalse); // sem especial
      expect(strongPassword('Se@1a'), isFalse); // curta
    });
    test('placa Mercosul', () {
      expect(validPlate('ABC1D23'), isTrue);
      expect(validPlate('ABC1234'), isFalse); // modelo antigo
      expect(validPlate('abc1d23'), isFalse);
      expect(maskPlate('abc-1d23x'), 'ABC1D23');
    });
    test('celular com DDD', () {
      expect(validPhone('(11) 91234-5678'), isTrue);
      expect(validPhone('(11) 1234-5678'), isFalse);
      expect(maskPhone('11912345678'), '(11) 91234-5678');
      expect(maskPhone('1'), '(1');
    });
  });

  group('Pix (BR Code)', () {
    // valores gerados pelo js/pix.js do site: os dois têm que dar o mesmo resultado
    test('igual ao do site', () {
      expect(pixPayload(80, 'CW1'), '00020101021226410014br.gov.bcb.pix0119pix@carwash.example520400005303986540580.005802BR5907CARWASH6009SAO PAULO62070503CW1630401F7');
      expect(pixPayload(220.5, 'ABCDE12345'), '00020101021226410014br.gov.bcb.pix0119pix@carwash.example5204000053039865406220.505802BR5907CARWASH6009SAO PAULO62140510ABCDE123456304E746');
      expect(pixPayload(1, 'X'), '00020101021226410014br.gov.bcb.pix0119pix@carwash.example52040000530398654041.005802BR5907CARWASH6009SAO PAULO62050501X63040AE6');
    });
  });

  group('horários', () {
    test('mesmo dia: a hora atual e as anteriores já passaram', () {
      final now = DateTime(2026, 11, 30, 10, 30);
      expect(slotPast('2026-11-30', '09:00', now), isTrue);
      expect(slotPast('2026-11-30', '10:00', now), isTrue);
      expect(slotPast('2026-11-30', '11:00', now), isFalse);
      expect(slotPast('2026-12-01', '08:00', now), isFalse);
    });
    test('7 dias a partir de hoje, virando o mês', () {
      final d = nextDays(DateTime(2026, 11, 28));
      expect(d.length, 7);
      expect(dayKey(d.first), '2026-11-28');
      expect(dayKey(d.last), '2026-12-04');
    });
    test('10 horários, 08:00 às 17:00', () {
      expect(AppConfig.slots.first, '08:00');
      expect(AppConfig.slots.last, '17:00');
      expect(AppConfig.slots.length, 10);
    });
    test('código CW-XXXXX', () {
      expect(newBookingCode((n) => 0), 'CW-00000');
      expect(RegExp(r'^CW-[0-9A-Z]{5}$').hasMatch(newBookingCode((n) => n - 1)), isTrue);
    });
  });

  group('regras de status (iguais ao site)', () {
    test('colaborador assume a lavagem ao iniciar', () {
      final up = statusChanges(mk(), Status.starting, by: 'Eziel', now: DateTime.utc(2026, 11, 30, 12));
      expect(up['staff'], 'Eziel');
      expect(up['arrived_at'], '2026-11-30T12:00:00.000Z');
    });
    test('admin não vira o colaborador', () {
      expect(statusChanges(mk(), Status.washing, by: 'Administrador').containsKey('staff'), isFalse);
    });
    test('não troca o colaborador depois, só ao iniciar de novo', () {
      expect(statusChanges(mk(staff: 'Eziel'), Status.washing, by: 'Lucas').containsKey('staff'), isFalse);
    });
    test('problema guarda o texto', () {
      expect(statusChanges(mk(), Status.problem, by: 'Eziel', note: 'Risco na porta')['problem'], 'Risco na porta');
    });
    test('pagar no local: concluir marca como pago, voltar desfaz', () {
      expect(statusChanges(mk(), Status.done, by: 'Eziel')['paid'], isTrue);
      final undo = statusChanges(mk(status: Status.done, paid: true), Status.washing, by: 'Eziel');
      expect(undo['paid'], isFalse);
      expect(undo['paid_at'], isNull);
    });
    test('Pix não muda o pagamento sozinho', () {
      expect(statusChanges(mk(pay: Pay.pix), Status.done, by: 'Eziel').containsKey('paid'), isFalse);
    });
  });

  group('painel do admin', () {
    test('indicadores', () {
      final now = DateTime(2026, 11, 30, 12);
      final list = [
        mk(price: 100, paid: true), // hoje, pago
        mk(price: 50, status: Status.washing), // hoje, em lavagem, a receber
        mk(price: 70, status: Status.problem, date: '2026-12-02'),
        mk(price: 999, status: Status.canceled), // cancelado não conta
        mk(price: 30, paid: true, date: '2026-10-15'), // outro mês
      ];
      final s = computeStats(list, now);
      expect(s.today, 2);
      expect(s.inProgress, 1);
      expect(s.problems, 1);
      expect(s.revenueMonth, 100);
      expect(s.receivable, 120);
      expect(s.byStatus[Status.canceled], 1);
      expect(s.byUnit['FMU Liberdade'], 4);
    });
  });

  group('mensagens de erro do login', () {
    test('cada causa tem o seu texto', () {
      expect(authMessage('invalid_credentials', '400'), 'E-mail ou senha incorretos.');
      expect(authMessage('email_not_confirmed', '400'), contains('não foi confirmado'));
      expect(authMessage('over_email_send_rate_limit', '429'), contains('limite de e-mails'));
      expect(authMessage(null, '429'), contains('Muitas tentativas'));
      expect(authMessage('unexpected_failure', '500'), contains('erro 500'));
      expect(authMessage(null, null), contains('Sem conexão'));
    });
  });
}
