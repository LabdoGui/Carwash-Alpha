// Carwash — lib/navegacao.dart
// Desenha a tela atual e faz a troca entre telas (navegação), o tema claro/escuro e os avisos (toast).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'banco_local.dart';
import 'regras_de_negocio.dart';
import 'tema.dart';

/// Avisa a tela que algo mudou (equivale ao render() da versão web).
class Carwash extends ChangeNotifier {
  void atualiza() => notifyListeners();
}

final app = Carwash();
final navigatorKey = GlobalKey<NavigatorState>();

/// false quando o app está em segundo plano (não sincroniza à toa).
bool appVisivel = true;

void render() => app.atualiza();

/// Telas que exigem cliente logado.
const protegidas = ['home', 'vehicles', 'mybookings', 'garage', 'services', 'unit', 'place', 'time', 'checkout', 'pix', 'card', 'confirm'];

/// Corrige a tela antes de desenhar (ex.: sem login volta para o login).
void validarTela() {
  if (protegidas.contains(S.screen) && S.user == null) S.screen = 'login';
  if (S.screen == 'place' && unitById(S.place?.id) == null) S.screen = 'unit';
  if (S.screen == 'admin' && !S.adminOk) S.screen = 'login';
  if (S.screen == 'staff' && !S.staffOk) S.screen = 'login';
  if (S.screen == 'services' && vehById(S.draft.vehicleId) == null) S.screen = S.user == null ? 'login' : 'garage';
  if (['time', 'checkout', 'pix'].contains(S.screen) && (S.draft.unit == null || svcById(S.draft.serviceId) == null)) {
    S.screen = S.resched != null && S.draft.unit != null ? 'time' : 'home';
  }
  if (S.screen == 'confirm' && S.last == null) S.screen = 'home';
}

/// Troca de tela.
void go(String to) {
  if (to != 'pix') S.pix = null;
  if (['home', 'mybookings', 'vehicles'].contains(to)) {
    releaseHold();
    S.resched = null;
    S.browse = false;
  }
  if (to == 'register' || to == 'login') S.terms = null;
  S.screen = to;
  S.nav++;
  fecharJanelas();
  render();
}

/// Para onde o botão Voltar (e o voltar do Android) leva em cada tela. null = sai do app.
String? destinoVoltar() => switch (S.screen) {
  'register' => 'login',
  'garage' || 'vehicles' || 'mybookings' || 'confirm' => 'home',
  'services' => 'garage',
  'unit' => S.browse ? 'home' : 'services',
  'place' => 'unit',
  'time' => S.resched != null ? 'mybookings' : 'unit',
  'checkout' => 'time',
  'pix' => 'checkout',
  _ => null,
};

/// Fecha janelas abertas por cima da tela (senha, reclamação, foto ampliada).
void fecharJanelas() {
  final nav = navigatorKey.currentState;
  if (nav == null) return;
  nav.popUntil((r) => r.isFirst);
}

/* ============ tema claro/escuro ============ */
final temaAtual = ValueNotifier<String>('light');

void setTheme(String t) {
  temaAtual.value = t;
  prefs.setString('carwash.theme', t);
  SystemChrome.setSystemUIOverlayStyle(t == 'dark' ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);
}

String curTheme() => temaAtual.value;

/* ============ aviso rápido (toast) ============ */
OverlayEntry? _toast;
Timer? _toastTimer;

void toast(String msg) {
  final ov = navigatorKey.currentState?.overlay;
  if (ov == null) return;
  _toast?.remove();
  _toastTimer?.cancel();
  final e = OverlayEntry(
    builder: (context) {
      final c = context.c;
      final w = MediaQuery.sizeOf(context).width;
      return Positioned(
        left: 0,
        right: 0,
        bottom: 22 + MediaQuery.paddingOf(context).bottom,
        child: IgnorePointer(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: w * .92),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(color: c.text, borderRadius: BorderRadius.circular(12), boxShadow: c.shadow),
                  child: Text(
                    msg,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.bg, fontWeight: FontWeight.w600, fontSize: 14, decoration: TextDecoration.none),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  _toast = e;
  ov.insert(e);
  _toastTimer = Timer(const Duration(milliseconds: 3200), () {
    if (_toast == e) {
      e.remove();
      _toast = null;
    }
  });
}
