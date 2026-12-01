// Carwash — lib/salvar_arquivo.dart
// Entrega um arquivo gerado pelo app (PDF ou Excel): na web, baixa; no celular, abre a janela de compartilhar/salvar.
import 'dart:typed_data';

import 'salvar_arquivo_io.dart' if (dart.library.js_interop) 'salvar_arquivo_web.dart' as impl;

/// Devolve true se o arquivo foi entregue.
Future<bool> salvarArquivo(Uint8List bytes, String nome, String tipo) => impl.salvarArquivo(bytes, nome, tipo);
