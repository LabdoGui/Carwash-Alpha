// Teste de tela: abre o app, confere o login e vai para o cadastro (rode com: flutter test).
import 'package:carwash/banco_local.dart';
import 'package:carwash/banco_supabase.dart';
import 'package:carwash/dados_demonstracao.dart';
import 'package:carwash/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('login e cadastro', (tester) async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SB.on = false;
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CarwashApp());
    await tester.pump();
    expect(find.text('Entrar'), findsWidgets);
    expect(find.text('Criar Conta'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    await tester.tap(find.text('Criar Conta'));
    await tester.pump();
    expect(find.text('Criar conta'), findsWidgets);
    expect(find.text('Regras e política de uso do app'), findsOneWidget);
    // sem preencher nada, mostra os erros
    await tester.ensureVisible(find.text('Criar conta').last);
    await tester.pump();
    await tester.tap(find.text('Criar conta').last);
    await tester.pump();
    expect(find.text('Informe nome e sobrenome.'), findsOneWidget);
    expect(find.textContaining('Não foi possível continuar'), findsOneWidget);
    expect(S.screen, 'register');
  });

  testWidgets('entra com a conta de demonstração', (tester) async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SB.on = false;
    D = loadDB();
    garantirContaDemo();
    S
      ..user = null
      ..screen = 'login';
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CarwashApp());
    await tester.pump();
    await tester.tap(find.text('Usar a conta de demonstração'));
    await tester.pump();
    await tester.pump();
    expect(S.screen, 'home');
    expect(find.text('Olá, Cliente!'), findsOneWidget);
  });

  testWidgets('cadastro recusado pelo servidor: erro no aviso do formulário, não nas regras', (tester) async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SB.on = true;
    addTearDown(() => SB.on = false);
    sbHttp = MockClient((req) async => http.Response('{"msg":"falhou"}', 500));
    D = loadDB();
    S
      ..user = null
      ..screen = 'register'
      ..terms = null;
    tester.view.physicalSize = const Size(390 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CarwashApp());
    await tester.pump();
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'Maria da Silva');
    await tester.enterText(campos.at(2), 'maria@gmail.com');
    await tester.enterText(campos.at(3), '11987654321');
    await tester.enterText(campos.at(4), 'Senha@123');
    await tester.tap(find.text('Concordo'));
    await tester.pump();
    await tester.tap(find.text('Criar conta').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('O servidor respondeu com erro 500'), findsOneWidget);
    expect(find.textContaining('Leia as regras'), findsNothing);
    expect(find.textContaining('Sem concordar'), findsNothing);
    expect(find.textContaining('Corrija'), findsNothing); // antes, o aviso culpava "Regras e política de uso"
    expect(S.screen, 'register');
  });
}
