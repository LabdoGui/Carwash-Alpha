// Carwash — lib/salvar_arquivo_web.dart
// Versão web: cria um link temporário e baixa o arquivo.
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<bool> salvarArquivo(Uint8List bytes, String nome, String tipo) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: tipo));
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = nome
    ..style.display = 'none';
  web.document.body?.append(a);
  a.click();
  a.remove();
  Future.delayed(const Duration(seconds: 4), () => web.URL.revokeObjectURL(url));
  return true;
}
