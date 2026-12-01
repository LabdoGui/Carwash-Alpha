// Carwash — lib/tour360_web.dart
// Versão web: iframe.
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

Widget visor(String url, String titulo) => HtmlElementView.fromTagName(
  key: ValueKey(url),
  tagName: 'iframe',
  onElementCreated: (Object e) {
    final f = e as web.HTMLIFrameElement;
    f
      ..src = url
      ..title = titulo
      ..allow = 'accelerometer; gyroscope; fullscreen'
      ..allowFullscreen = true;
    f.style
      ..border = '0'
      ..width = '100%'
      ..height = '100%';
  },
);
