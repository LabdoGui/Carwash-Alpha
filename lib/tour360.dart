// Carwash — lib/tour360.dart
// Mostra uma página da internet dentro do app (tour 360°: Google Street View ou foto 360° no Pannellum).
// Na web é um iframe; no celular, um WebView.
import 'package:material_ui/material_ui.dart';

import 'tour360_io.dart' if (dart.library.js_interop) 'tour360_web.dart' as impl;

class VisorWeb extends StatelessWidget {
  final String url, titulo;
  const VisorWeb({super.key, required this.url, required this.titulo});
  @override
  Widget build(BuildContext context) => Semantics(label: titulo, container: true, child: impl.visor(url, titulo));
}
