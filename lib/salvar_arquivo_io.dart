// Carwash — lib/salvar_arquivo_io.dart
// Versão celular: grava o arquivo e abre a janela do sistema para salvar, abrir ou enviar (WhatsApp, e-mail, Drive...).
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<bool> salvarArquivo(Uint8List bytes, String nome, String tipo) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$nome');
  await f.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(f.path, mimeType: tipo, name: nome)],
      subject: nome,
    ),
  );
  return true;
}
