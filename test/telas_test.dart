// Teste de tela: abre o app, confere o login e vai para o cadastro (rode com: flutter test).
import 'package:carwash/banco_local.dart';
import 'package:carwash/banco_supabase.dart';
import 'package:carwash/dados_demonstracao.dart';
import 'package:carwash/main.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
