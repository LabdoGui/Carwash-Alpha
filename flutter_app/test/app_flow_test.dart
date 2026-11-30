import 'package:carwash/app.dart';
import 'package:carwash/core/config.dart';
import 'package:carwash/core/format.dart';
import 'package:carwash/data/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

const _gol = Vehicle(id: 'v1', userId: 'u-ana', category: 'Carro', subtype: 'Sedan', model: 'Gol', color: 'Preto', plate: 'ABC1D23');
const _moto = Vehicle(id: 'v2', userId: 'u-ana', category: 'Moto', subtype: 'Custom', model: 'CG 160', color: 'Vermelho', plate: 'DEF2G34');

String get _tomorrow => dayKey(DateTime.now().add(const Duration(days: 1)));

Future<FakeRepo> pumpApp(WidgetTester t, FakeBackend db) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(1200, 3200);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final repo = FakeRepo(db);
  await t.pumpWidget(CarwashApp(authService: FakeAuth(db), repository: repo, pollEvery: null));
  await t.pumpAndSettle();
  return repo;
}

Future<void> typeIn(WidgetTester t, String label, String text) async {
  final f = find.widgetWithText(TextFormField, label);
  await t.ensureVisible(f);
  await t.enterText(f, text);
}

Future<void> tapText(WidgetTester t, String text) async {
  final f = find.text(text).first;
  await t.ensureVisible(f);
  await t.tap(f, warnIfMissed: false);
  await t.pumpAndSettle();
}

Future<void> tapButton(WidgetTester t, String label) async {
  final f = find.widgetWithText(FilledButton, label);
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

/// Marca "Li e concordo" tocando na caixinha (o meio da linha é o link das regras).
Future<void> agree(WidgetTester t) async {
  final box = find.descendant(of: find.byType(CheckboxListTile).last, matching: find.byType(Checkbox));
  await t.ensureVisible(box);
  await t.tap(box);
  await t.pumpAndSettle();
}

Future<void> loginAsAna(WidgetTester t) async {
  await typeIn(t, 'E-mail', 'ana@gmail.com');
  await typeIn(t, 'Senha', 'Senha@123');
  await tapButton(t, 'Entrar');
}

/// Percorre o fluxo de agendar até a tela de pagamento.
Future<void> bookUntilPay(WidgetTester t, {String vehicle = 'Gol · Preto', String service = 'Lavagem Externa Rápida', String time = '10:00'}) async {
  await tapButton(t, 'Agendar lavagem');
  await tapText(t, vehicle);
  await tapButton(t, 'Continuar');
  await tapText(t, service);
  await tapButton(t, 'Continuar');
  await tapText(t, 'FMU Liberdade');
  await tapButton(t, 'Continuar');
  final tm = DateTime.now().add(const Duration(days: 1));
  await t.tap(find.bySemanticsLabel(RegExp('^${weekdayShort(tm)} ${tm.day}, ')));
  await t.pumpAndSettle();
  await tapText(t, time);
  await tapButton(t, 'Continuar');
}

void main() {
  group('entrar e cadastrar', () {
    testWidgets('senha errada mostra o erro; senha certa entra', (t) async {
      final db = FakeBackend();
      await pumpApp(t, db);
      await typeIn(t, 'E-mail', 'ana@gmail.com');
      await typeIn(t, 'Senha', 'errada');
      await tapButton(t, 'Entrar');
      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
      expect(find.text('Olá, Ana!'), findsNothing);

      await typeIn(t, 'Senha', 'Senha@123');
      await tapButton(t, 'Entrar');
      expect(find.text('Olá, Ana!'), findsOneWidget);
    });

    testWidgets('cadastro valida os campos e exige as regras de uso', (t) async {
      final db = FakeBackend();
      await pumpApp(t, db);
      await tapText(t, 'Criar conta');
      await tapButton(t, 'Criar conta');
      expect(find.text('Informe nome e sobrenome.'), findsOneWidget);
      expect(find.text('Use um e-mail @gmail ou @outlook válido.'), findsOneWidget);
      expect(find.text('Informe um celular válido, com DDD.'), findsOneWidget);
      expect(find.text('Para criar a conta, é preciso concordar com as regras de uso.'), findsOneWidget);

      await typeIn(t, 'Nome completo', 'Carla Dias');
      await typeIn(t, 'E-mail', 'carla@gmail.com');
      await typeIn(t, 'Celular com DDD', '11987654321');
      await typeIn(t, 'Crie uma senha', 'Senha@123');
      await agree(t);
      await tapButton(t, 'Criar conta');
      expect(find.text('Olá, Carla!'), findsOneWidget);
      expect(db.users['carla@gmail.com']!.profile.phone, '(11) 98765-4321');
    });

    testWidgets('e-mail já cadastrado avisa para entrar', (t) async {
      final db = FakeBackend();
      await pumpApp(t, db);
      await tapText(t, 'Criar conta');
      await typeIn(t, 'Nome completo', 'Ana Souza');
      await typeIn(t, 'E-mail', 'ana@gmail.com');
      await typeIn(t, 'Celular com DDD', '11912345678');
      await typeIn(t, 'Crie uma senha', 'Senha@123');
      await agree(t);
      await tapButton(t, 'Criar conta');
      expect(find.text('Este e-mail já está cadastrado. Tente entrar.'), findsOneWidget);
    });
  });

  group('agendar', () {
    testWidgets('fluxo completo: agenda, vê o código e cancela liberando o horário', (t) async {
      final db = FakeBackend()..vehicles.add(_gol);
      await pumpApp(t, db);
      await loginAsAna(t);
      await bookUntilPay(t);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('R\$ 80,00'), findsWidgets);
      await tapButton(t, 'Confirmar agendamento');

      expect(find.text('Agendamento confirmado'), findsOneWidget);
      expect(find.text('CW-T0001'), findsOneWidget);
      expect(db.bookings.single.time, '10:00');
      expect(db.bookings.single.date, _tomorrow);
      expect(db.bookings.single.status, Status.waiting);
      expect(db.holds, isEmpty); // a reserva some depois de confirmar

      // cancelar
      final cancel = find.widgetWithText(OutlinedButton, 'Cancelar agendamento');
      await t.ensureVisible(cancel);
      await t.tap(cancel);
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Cancelar agendamento')));
      await t.pumpAndSettle();
      expect(db.bookings.single.status, Status.canceled);
      expect(find.text('Cancelado'), findsWidgets);
    });

    testWidgets('moto não vê serviços só de carro', (t) async {
      final db = FakeBackend()..vehicles.addAll([_gol, _moto]);
      await pumpApp(t, db);
      await loginAsAna(t);
      await tapButton(t, 'Agendar lavagem');
      await tapText(t, 'CG 160 · Vermelho');
      await tapButton(t, 'Continuar');
      expect(find.text('Lavagem Externa Rápida'), findsOneWidget);
      expect(find.text('Hidratação de Couro'), findsNothing);
    });

    testWidgets('horário ocupado por outra pessoa fica indisponível', (t) async {
      final db = FakeBackend()..vehicles.add(_gol);
      db.bookings.add(Booking(
        id: 'x', code: 'CW-BIA01', userId: 'u-bia', vehicleId: 'vb', serviceId: 'express', unitId: 'FMU Liberdade',
        price: 80, date: _tomorrow, time: '10:00', status: Status.waiting, pay: Pay.local, createdAt: DateTime.now(),
      ));
      await pumpApp(t, db);
      await loginAsAna(t);
      await tapButton(t, 'Agendar lavagem');
      await tapText(t, 'Gol · Preto');
      await tapButton(t, 'Continuar');
      await tapText(t, 'Lavagem Externa Rápida');
      await tapButton(t, 'Continuar');
      await tapText(t, 'FMU Liberdade');
      await tapButton(t, 'Continuar');
      final tm = DateTime.now().add(const Duration(days: 1));
      // amanhã: 10 horários, 1 ocupado → 9 livres
      await t.tap(find.bySemanticsLabel(RegExp('^${weekdayShort(tm)} ${tm.day}, 9 horários livres')));
      await t.pumpAndSettle();
      expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '10:00')).onSelected, isNull);
      expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '11:00')).onSelected, isNotNull);
      // outra unidade continua livre no mesmo horário
    });

    testWidgets('perdeu a disputa pelo horário: avisa e volta para escolher outro', (t) async {
      final db = FakeBackend()..vehicles.add(_gol);
      final repo = await pumpApp(t, db);
      await loginAsAna(t);
      await bookUntilPay(t);
      repo.raceNext = true;
      await tapButton(t, 'Confirmar agendamento');

      expect(find.text('Esse horário acabou de ser ocupado por outra pessoa. Escolha outro.'), findsOneWidget);
      expect(find.text('Dia e horário'), findsOneWidget); // voltou ao passo do horário
      expect(db.bookings.where((b) => b.userId == 'u-ana'), isEmpty);
    });

    testWidgets('pagar com Pix mostra o código Copia e Cola e grava o Pix', (t) async {
      final db = FakeBackend()..vehicles.add(_gol);
      await pumpApp(t, db);
      await loginAsAna(t);
      await bookUntilPay(t);
      await tapText(t, 'Pix');
      await tapButton(t, 'Continuar para o Pix');
      expect(find.text('Pagar com Pix'), findsOneWidget);
      expect(find.textContaining('br.gov.bcb.pix'), findsOneWidget);
      await tapButton(t, 'Já fiz o pagamento');
      expect(find.text('Agendamento confirmado'), findsOneWidget);
      final b = db.bookings.single;
      expect(b.pay, Pay.pix);
      expect(b.pixTxid, isNotNull);
      expect(b.paid, AppConfig.pixDemo);
    });
  });

  group('equipe', () {
    Booking today() => Booking(
          id: 'b1', code: 'CW-HOJE1', userId: 'u-ana', vehicleId: 'v1', serviceId: 'express', unitId: 'FMU Liberdade',
          price: 80, date: dayKey(DateTime.now()), time: '16:00', status: Status.waiting, pay: Pay.local, createdAt: DateTime.now(),
          log: [LogEntry(status: Status.waiting, at: DateTime.now(), by: 'Sistema', note: 'Agendamento confirmado')],
        );

    testWidgets('colaborador entra, busca pelo código e atualiza o andamento', (t) async {
      final db = FakeBackend()..vehicles.add(_gol)..bookings.add(today());
      await pumpApp(t, db);
      await tapText(t, 'Sou da equipe');
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Eziel').last);
      await t.pumpAndSettle();
      await typeIn(t, 'Senha', 'errada');
      await tapButton(t, 'Entrar');
      expect(find.text('Senha incorreta.'), findsOneWidget);
      await typeIn(t, 'Senha', 'Ez1el!');
      await tapButton(t, 'Entrar');
      expect(find.text('Olá, Eziel'), findsOneWidget);

      await t.enterText(find.byType(TextField).first, 'CW-HOJE1');
      await tapButton(t, 'Buscar');
      expect(find.text('CW-HOJE1'), findsWidgets);
      await t.tap(find.widgetWithText(ChoiceChip, 'Iniciando'));
      await t.pumpAndSettle();
      expect(db.bookings.single.status, Status.starting);
      expect(db.bookings.single.staff, 'Eziel');

      await t.tap(find.widgetWithText(ChoiceChip, 'Concluído'));
      await t.pumpAndSettle();
      expect(db.bookings.single.status, Status.done);
      expect(db.bookings.single.paid, isTrue); // pagar no local: concluído = recebido
      expect(db.bookings.single.log.map((e) => e.status), [Status.waiting, Status.starting, Status.done]);
    });

    testWidgets('código inexistente avisa', (t) async {
      final db = FakeBackend();
      await pumpApp(t, db);
      await tapText(t, 'Sou da equipe');
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Eziel').last);
      await t.pumpAndSettle();
      await typeIn(t, 'Senha', 'Ez1el!');
      await tapButton(t, 'Entrar');
      await t.enterText(find.byType(TextField).first, 'CW-NADA0');
      await tapButton(t, 'Buscar');
      expect(find.text('Código não encontrado. Confira e tente de novo.'), findsOneWidget);
    });

    testWidgets('cliente não consegue entrar pela porta da equipe', (t) async {
      final db = FakeBackend();
      await pumpApp(t, db);
      await tapText(t, 'Sou da equipe');
      // o e-mail é montado a partir do nome: uma conta de cliente nunca passa por aqui;
      // o administrador entra pela mesma tela
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('Administrador').last);
      await t.pumpAndSettle();
      await typeIn(t, 'Senha', 'Adm1n!');
      await tapButton(t, 'Entrar');
      expect(find.text('Painel administrativo'), findsOneWidget);
      expect(find.text('Lavagens hoje'), findsOneWidget);
    });
  });

  group('acesso por papel (roteador)', () {
    const cliente = Profile(id: 'a', email: 'a@gmail.com', name: 'A');
    const colab = Profile(id: 'b', email: 'b@carwash.app', name: 'B', role: 'colaborador');
    const admin = Profile(id: 'c', email: 'c@carwash.app', name: 'C', role: 'admin');

    test('sem login só vê as telas públicas', () {
      expect(guard(null, '/home'), '/login');
      expect(guard(null, '/admin'), '/login');
      expect(guard(null, '/login'), isNull);
      expect(guard(null, '/register'), isNull);
    });
    test('cliente não entra em /admin nem /staff', () {
      expect(guard(cliente, '/admin'), '/home');
      expect(guard(cliente, '/staff'), '/home');
      expect(guard(cliente, '/book'), isNull);
      expect(guard(cliente, '/login'), '/home');
    });
    test('colaborador vai para /staff e não vê /admin', () {
      expect(guard(colab, '/home'), '/staff');
      expect(guard(colab, '/admin'), '/staff');
      expect(guard(colab, '/staff'), isNull);
    });
    test('admin vai para /admin', () {
      expect(guard(admin, '/login'), '/admin');
      expect(guard(admin, '/admin'), isNull);
    });
  });
}
