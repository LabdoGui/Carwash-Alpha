// Carwash — lib/instalar_web.dart
// Versão web: usa as funções carwashPodeInstalar/carwashInstalar criadas em web/index.html
// (elas guardam o evento "beforeinstallprompt" do navegador).
import 'dart:js_interop';

import 'package:web/web.dart' as web;

@JS('carwashPodeInstalar')
external JSBoolean? _pode();

@JS('carwashInstalar')
external JSPromise<JSAny?>? _instalar();

bool podeInstalar() {
  try {
    return _pode()?.toDart ?? false;
  } catch (_) {
    return false;
  }
}

Future<void> instalar() async {
  try {
    await _instalar()?.toDart;
  } catch (_) {}
}

void iniciarInstalacao(void Function() mudou) {
  void avisa(web.Event _) => mudou();
  web.window.addEventListener('carwash-instalavel', avisa.toJS);
}
