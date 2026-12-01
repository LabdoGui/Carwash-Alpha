// Testes das regras do Carwash (rode com: flutter test).
import 'dart:convert';
import 'dart:io';

import 'package:carwash/banco_local.dart';
import 'package:carwash/banco_supabase.dart';
import 'package:carwash/comprovante_pdf.dart';
import 'package:carwash/config.dart';
import 'package:carwash/dados_demonstracao.dart';
import 'package:carwash/exportar_excel.dart';
import 'package:carwash/modelos.dart';
import 'package:carwash/painel_admin.dart';
import 'package:carwash/pix.dart';
import 'package:carwash/regras_de_negocio.dart';
import 'package:carwash/utilidades.dart';
import 'package:carwash/validacoes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Usuario _cliente() =>
    Usuario(id: 'u1', name: 'Maria da Silva', email: 'maria@gmail.com', phone: '(11) 98765-4321', socialName: 'Mari', useSocial: true);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SB.on = false; // testes no modo local (sem nuvem)
    D = Banco();
    S.user = null;
    S.draft = Rascunho();
  });

  group('utilidades', () {
    test('dinheiro no formato brasileiro', () {
      expect(money(80), 'R\$ 80,00');
      expect(money(1234.5), 'R\$ 1.234,50');
      expect(money(1234567.891), 'R\$ 1.234.567,89');
    });
    test('datas', () {
      expect(brDate('2026-12-01'), '01/12/2026');
      expect(wkShort('2026-12-01'), 'ter');
      expect(wkLong('2026-12-06'), 'domingo');
      expect(mesAno(DateTime(2026, 3, 1)), 'março de 2026');
      expect(dkey(DateTime(2026, 1, 5)), '2026-01-05');
    });
    test('porcentagem com vírgula', () {
      expect(pctS(1, 8), '12,5%');
      expect(pctS(1, 2), '50%');
      expect(pctS(0, 0), '0%');
    });
    test('nome social é usado quando a pessoa escolhe', () {
      expect(_cliente().dispName, 'Mari');
      expect(firstName('  Maria da Silva '), 'Maria');
    });
  });

  group('validações', () {
    test('e-mail só @gmail/@outlook', () {
      expect(emailRe.hasMatch('a@gmail.com'), isTrue);
      expect(emailRe.hasMatch('a@outlook.com.br'), isTrue);
      expect(emailRe.hasMatch('a@yahoo.com'), isFalse);
    });
    test('senha forte', () {
      expect(strongPass('Senha@123'), isTrue);
      expect(strongPass('senha123'), isFalse);
    });
    test('celular com máscara', () {
      expect(maskPhone('11987654321'), '(11) 98765-4321');
      expect(maskPhone('119'), '(11) 9');
      expect(validPhone('(11) 98765-4321'), isTrue);
      expect(validPhone('(11) 8765-4321'), isFalse);
    });
    test('placa Mercosul', () {
      expect(maskPlate('abc-1d23x'), 'ABC1D23');
      expect(plateRe.hasMatch('ABC1D23'), isTrue);
      expect(plateRe.hasMatch('ABC1234'), isFalse);
    });
    test('senha embaralhada igual à versão web (SHA-256)', () {
      expect(hashPw('A@gmail.com', 'x'), hashPw('a@gmail.com', 'x'));
      expect(hashPw('a@gmail.com', 'x').length, 64);
    });
  });

  group('Pix', () {
    test('CRC16 do padrão BR Code', () {
      expect(crc16('123456789'), '29B1'); // CRC-16/CCITT-FALSE
    });
    test('código Copia e Cola', () {
      final p = pixPayload(170, 'CWTESTE');
      expect(p, startsWith('000201010212'));
      expect(p, contains('br.gov.bcb.pix'));
      expect(p, contains('5406170.00'));
      expect(p.substring(p.length - 8, p.length - 4), '6304');
      expect(crc16(p.substring(0, p.length - 4)), p.substring(p.length - 4));
    });
  });

  group('agendamento', () {
    setUp(() {
      final u = _cliente();
      D.users.add(u);
      D.vehicles.add(Veiculo(id: 'v1', userId: u.id, cat: 'Carro', sub: 'Sedan', model: 'Corolla', color: 'Prata', plate: 'ABC1D23'));
      S.user = u;
    });

    test('cria o agendamento e ocupa o horário', () {
      final amanha = dkey(DateTime.now().add(const Duration(days: 1)));
      S.draft = Rascunho(vehicleId: 'v1', serviceId: 'simples', unit: 'FMU Liberdade', date: amanha, time: '10:00');
      final b = createBooking('local', false)!;
      expect(b.code, matches(RegExp(r'^CW-[A-Z0-9]{5}$')));
      expect(b.price, 170);
      expect(b.status, 'Aguardando');
      expect(bookedAt('FMU Liberdade', amanha, '10:00'), isTrue);
      expect(slotFree('FMU Liberdade', amanha, '10:00'), isFalse);
      expect(slotFree('FMU Liberdade', amanha, '11:00'), isTrue);
    });

    test('pagamento no local vira recebido ao concluir', () {
      final amanha = dkey(DateTime.now().add(const Duration(days: 1)));
      S.draft = Rascunho(vehicleId: 'v1', serviceId: 'ducha', unit: 'FMU Centro', date: amanha, time: '09:00');
      final b = createBooking('local', false)!;
      setStatus(b, 'Iniciando', '', 'Eziel');
      expect(b.staff, 'Eziel');
      expect(b.arrivedAt, isNotNull);
      setStatus(b, 'Concluído', '', 'Eziel');
      expect(b.paid, isTrue);
      setStatus(b, 'Em Lavagem', '', 'Administrador');
      expect(b.paid, isFalse);
      setStatus(b, 'Com Problema', 'Risco na porta', 'Eziel');
      expect(hadProblem(b), isTrue);
      expect(probText(b), 'Risco na porta');
    });

    test('reserva de 15 minutos esconde o horário dos outros clientes', () {
      final amanha = dkey(DateTime.now().add(const Duration(days: 1)));
      S.draft = Rascunho(vehicleId: 'v1', serviceId: 'ducha', unit: 'FMU Centro', date: amanha, time: '14:00');
      holdSlot();
      expect(D.holds, hasLength(1));
      expect(heldAt('FMU Centro', amanha, '14:00'), isFalse); // para quem reservou, continua livre
      S.user = Usuario(id: 'outro', name: 'Outro Cliente', email: 'o@gmail.com');
      expect(heldAt('FMU Centro', amanha, '14:00'), isTrue);
    });

    test('busca pelo código com ou sem "CW-"', () {
      final amanha = dkey(DateTime.now().add(const Duration(days: 1)));
      S.draft = Rascunho(vehicleId: 'v1', serviceId: 'ducha', unit: 'FMU Centro', date: amanha, time: '15:00');
      final b = createBooking('pix', true)!;
      expect(findBooking(b.code)?.id, b.id);
      expect(findBooking(b.code.substring(3).toLowerCase())?.id, b.id);
      expect(findBooking('CW-NAOEXISTE'), isNull);
    });

    test('dados salvos e lidos de novo ficam iguais', () {
      final amanha = dkey(DateTime.now().add(const Duration(days: 1)));
      S.draft = Rascunho(vehicleId: 'v1', serviceId: 'ducha', unit: 'FMU Centro', date: amanha, time: '16:00', obs: 'Tapete');
      createBooking('pix', false);
      final antes = jsonEncode(D.toJson());
      final lido = loadDB();
      expect(jsonEncode(lido.toJson()), antes);
    });
  });

  group('demonstração e painel', () {
    test('carrega e remove os dados de exemplo', () {
      expect(seedDemo(), isTrue);
      expect(D.users.where((u) => u.demo), hasLength(10));
      expect(D.bookings.length, greaterThan(40));
      // nenhum horário duplicado na mesma unidade
      final vivos = D.bookings.where((b) => b.status != 'Cancelado').map((b) => '${b.unit}|${b.date}|${b.time}');
      expect(vivos.toSet().length, vivos.length);
      final a = adminStats(), x = adminExtra();
      expect(a.today, isNotEmpty);
      expect(a.weeks, hasLength(6));
      expect(x.months, hasLength(6));
      expect(x.top, isNotNull);
      clearDemo();
      expect(D.bookings, isEmpty);
    });
    test('semana começa na segunda-feira', () {
      expect(weekStart(DateTime(2026, 12, 6)), DateTime(2026, 11, 30)); // domingo → segunda anterior
      expect(weekStart(DateTime(2026, 12, 1)), DateTime(2026, 11, 30));
    });
  });

  group('arquivos', () {
    test('planilha .xlsx é um ZIP válido', () {
      final bytes = xlsxBytes([
        Planilha('Teste', [
          ['Nome', 'Valor', '%'],
          ['A', XlsNum.money(10.5), XlsNum.pct(.125)],
        ]),
      ]);
      expect(bytes.sublist(0, 4), [0x50, 0x4b, 0x03, 0x04]);
      final txt = latin1.decode(bytes, allowInvalid: true);
      expect(txt, contains('xl/worksheets/sheet1.xml'));
      expect(txt, contains('<v>10.5</v>'));
    });
    test('comprovante em PDF', () async {
      final u = _cliente();
      D.users.add(u);
      D.vehicles.add(Veiculo(id: 'v1', userId: u.id, cat: 'Carro', sub: 'Sedan', model: 'Corolla', color: 'Prata', plate: 'ABC1D23'));
      final b = Agendamento(
        id: 'b1',
        code: 'CW-ABCDE',
        userId: 'u1',
        vehicleId: 'v1',
        serviceId: 'simples',
        price: 170,
        unit: 'FMU Liberdade',
        date: '2026-12-02',
        time: '10:00',
        pay: 'pix',
        obs: 'Cuidado (porta) \\ traseira — ok',
      );
      final jpg = File('assets/img/logo-comprovante.jpg').readAsBytesSync();
      final pdf = receiptPdf(b, jpg);
      final txt = latin1.decode(pdf);
      expect(txt, startsWith('%PDF-1.4'));
      expect(txt, endsWith('%%EOF'));
      expect(txt, contains('CW-ABCDE'));
      expect(txt, contains(r'Cuidado \(porta\) \\ traseira'));
      // a tabela xref aponta para o lugar certo de cada objeto
      final xref = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(txt)!.group(1)!);
      expect(txt.substring(xref, xref + 4), 'xref');
      final offs = RegExp(r'(\d{10}) 00000 n').allMatches(txt).map((m) => int.parse(m.group(1)!)).toList();
      for (var i = 0; i < offs.length; i++) {
        expect(txt.substring(offs[i], offs[i] + '${i + 1} 0 obj'.length), '${i + 1} 0 obj');
      }
    });
  });

  group('contas de demonstração', () {
    test('a conta demo é criada no modo local, com um carro e a senha certa', () {
      garantirContaDemo();
      garantirContaDemo(); // não duplica
      final demo = D.users.where((u) => u.email == demoEmail).toList();
      expect(demo, hasLength(1));
      expect(demo.single.hash, hashPw(demoEmail, demoSenha));
      expect(D.vehicles.where((v) => v.userId == demo.single.id).single.plate, 'DEM2A26');
      expect(plateRe.hasMatch('DEM2A26'), isTrue);
    });
    test('login aceita o e-mail da conta demo; cadastro continua só @gmail/@outlook', () {
      expect(emailLoginRe.hasMatch(demoEmail), isTrue);
      expect(emailLoginRe.hasMatch('ana@gmail.com'), isTrue);
      expect(emailLoginRe.hasMatch('ana@yahoo.com'), isFalse);
      expect(emailRe.hasMatch(demoEmail), isFalse);
      expect(strongPass(demoSenha), isTrue);
    });
    test('clientes de exemplo entram com Demo@2026', () {
      seedDemo();
      final ana = D.users.firstWhere((u) => u.email == 'ana.lima.demo@gmail.com');
      expect(ana.hash, hashPw('ana.lima.demo@gmail.com', demoSenhaExemplos));
      expect(D.users.any((u) => u.email == 'camila.rocha.demo@outlook.com'), isTrue);
      expect(D.users.any((u) => u.email == 'joao.pedro.alves.demo@gmail.com'), isTrue);
    });
  });

  test('configuração: 12 serviços, 9 unidades e 10 horários', () {
    expect(servicos, hasLength(12));
    expect(unidades, hasLength(9));
    expect(slots.first, '08:00');
    expect(slots.last, '17:00');
  });
}
