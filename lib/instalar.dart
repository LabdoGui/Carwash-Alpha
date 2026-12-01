// Carwash — lib/instalar.dart
// Botão "Instalar aplicativo no celular" da versão web (PWA). No app Android ele não aparece.
import 'instalar_io.dart' if (dart.library.js_interop) 'instalar_web.dart' as impl;

/// true quando o navegador oferece instalar o app.
bool podeInstalar() => impl.podeInstalar();

/// Abre a janela de instalação do navegador.
Future<void> instalar() => impl.instalar();

/// Começa a ouvir o aviso do navegador de que o app pode ser instalado.
void iniciarInstalacao(void Function() mudou) => impl.iniciarInstalacao(mudou);
