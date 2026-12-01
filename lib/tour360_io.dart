// Carwash — lib/tour360_io.dart
// Versão celular: WebView (Android e iOS). Em outros sistemas, mostra um botão para abrir no navegador.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget visor(String url, String titulo) {
  if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)) {
    return _Visor(key: ValueKey(url), url: url);
  }
  return Center(
    child: TextButton(
      onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      child: const Text('Abrir o tour 360° no navegador', style: TextStyle(color: Color(0xFFCBD5E1))),
    ),
  );
}

class _Visor extends StatefulWidget {
  final String url;
  const _Visor({super.key, required this.url});
  @override
  State<_Visor> createState() => _VisorState();
}

class _VisorState extends State<_Visor> {
  late final WebViewController _c = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(const Color(0xFF0B1220))
    ..loadRequest(Uri.parse(widget.url));

  @override
  Widget build(BuildContext context) =>
      WebViewWidget(controller: _c, gestureRecognizers: {Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer())});
}
