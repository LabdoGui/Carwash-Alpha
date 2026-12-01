// Carwash — lib/main.dart
// Inicia o app: lê os dados guardados, o tema e o login, desenha a tela atual e mantém tudo atualizado.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'banco_local.dart';
import 'banco_supabase.dart';
import 'dados_demonstracao.dart';
import 'eventos.dart';
import 'instalar.dart';
import 'interface.dart';
import 'navegacao.dart';
import 'tema.dart';
import 'telas/tela_admin.dart';
import 'telas/tela_cadastro.dart';
import 'telas/tela_colaborador.dart';
import 'telas/tela_confirmacao.dart';
import 'telas/tela_horario.dart';
import 'telas/tela_inicio.dart';
import 'telas/tela_login.dart';
import 'telas/tela_meus_agendamentos.dart';
import 'telas/tela_pagamento.dart';
import 'telas/tela_servicos.dart';
import 'telas/tela_unidades.dart';
import 'telas/tela_veiculos.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  iniciar();
  runApp(const CarwashApp());
}

/// Lê o que estava guardado: tema, dados e login.
void iniciar() {
  final t = prefs.getString('carwash.theme');
  final sistema = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  temaAtual.value = t == 'light' || t == 'dark' ? t! : (sistema == Brightness.dark ? 'dark' : 'light');
  D = loadDB();
  garantirContaDemo();
  try {
    sbInit();
    final id = SB.on ? (SB.ses?.role == 'cliente' ? SB.ses?.uid : null) : prefs.getString('carwash.session');
    final u = id == null ? null : D.userById(id);
    if (u != null) {
      S.user = u;
      S.screen = 'home';
    }
  } catch (_) {}
  iniciarInstalacao(() {
    if (S.screen == 'login') render();
  });
  // a cada 3 s: na web, percebe mudanças feitas em outra aba; a cada minuto, redesenha (horários que passaram)
  var n = 0;
  Timer.periodic(const Duration(seconds: 3), (_) async {
    n++;
    final mudou = await recarregarSeMudou();
    if (mudou || (n % 20 == 0 && ['mybookings', 'admin', 'time', 'home'].contains(S.screen))) render();
  });
}

class CarwashApp extends StatefulWidget {
  const CarwashApp({super.key});
  @override
  State<CarwashApp> createState() => _CarwashAppState();
}

class _CarwashAppState extends State<CarwashApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    appVisivel = state == AppLifecycleState.resumed;
    if (appVisivel) render();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: temaAtual,
    builder: (context, tema, _) {
      final c = tema == 'dark' ? Cores.escuro : Cores.claro;
      return MaterialApp(
        title: 'Carwash — Qualidade e Brilho Impecável para o seu Veículo',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: temaCarwash(c),
        color: c.primary,
        locale: const Locale('pt', 'BR'),
        home: AnnotatedRegion<SystemUiOverlayStyle>(
          value: (tema == 'dark' ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: c.bg,
          ),
          child: const Raiz(),
        ),
      );
    },
  );
}

/// A página: cabeçalho, tela atual e rodapé, centralizados (como o .app do site).
class Raiz extends StatelessWidget {
  const Raiz({super.key});
  // As telas são criadas sem "const" de propósito: assim são redesenhadas a cada render() (os dados ficam em D e S).

  Widget _tela() => switch (S.screen) {
    'register' => TelaCadastro(),
    'home' => TelaInicio(),
    'garage' => TelaVeiculos(gerenciar: false),
    'vehicles' => TelaVeiculos(gerenciar: true),
    'mybookings' => TelaMeusAgendamentos(),
    'services' => TelaServicos(),
    'unit' => TelaUnidades(),
    'place' => TelaUnidade(),
    'time' => TelaHorario(),
    'checkout' => TelaCheckout(),
    'pix' => TelaPix(),
    'confirm' => TelaConfirmacao(),
    'staff' => TelaColaborador(),
    'admin' => TelaAdmin(),
    _ => TelaLogin(),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          validarTela();
          final w = MediaQuery.sizeOf(context).width, largo = w >= 900;
          final admin = S.screen == 'admin', login = S.screen == 'login';
          final maxW = admin ? 1240.0 : (largo ? (login ? 1080.0 : 700.0) : 460.0);
          final pad = admin ? const EdgeInsets.fromLTRB(24, 18, 24, 40) : EdgeInsets.fromLTRB(18, login && largo ? 20 : 14, 18, 28);
          return PopScope(
            canPop: S.screen == 'login' || S.screen == 'home',
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) voltar();
            },
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, k) => SingleChildScrollView(
                  key: ValueKey('tela-${S.nav}'),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxW, minHeight: k.maxHeight),
                      child: Padding(
                        padding: pad,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Cabecalho(), // sem const: redesenha quando muda a tela ou o tema
                                FocusTraversalGroup(
                                  child: KeyedSubtree(key: ValueKey('${S.screen}-${S.nav}'), child: _tela()),
                                ),
                              ],
                            ),
                            Rodape(sair: logout),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
