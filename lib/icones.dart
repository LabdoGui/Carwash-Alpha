// Carwash — lib/icones.dart
// Ícones (os mesmos desenhos SVG do site) e o logotipo da Carwash usado nas telas.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'tema.dart';

const _ic = {
  'car': '<path d="M3 13l1.8-5A2 2 0 0 1 6.7 6.7h10.6a2 2 0 0 1 1.9 1.3L21 13"/><rect x="3" y="13" width="18" height="5" rx="1.5"/><circle cx="7.5" cy="18" r="1.7"/><circle cx="16.5" cy="18" r="1.7"/>',
  'moto': '<circle cx="5.5" cy="16" r="3"/><circle cx="18.5" cy="16" r="3"/><path d="M5.5 16l3-6h5l3 6"/><path d="M13.5 10l-1.5-3h-2.5M15.5 7H18"/>',
  'sun': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  'moon': '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
  'check': '<path d="M20 6L9 17l-5-5"/>',
  'back': '<path d="M15 18l-6-6 6-6"/>',
  'chev': '<path d="M9 18l6-6-6-6"/>',
  'eye': '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
  'eyeoff': '<path d="M3 3l18 18M10.6 6.1A9.8 9.8 0 0 1 12 5c6.5 0 10 7 10 7a17 17 0 0 1-3.2 4.2M6.6 6.7C3.7 8.5 2 12 2 12s3.5 7 10 7c1.7 0 3.2-.4 4.5-1"/>',
  'copy': '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15V6a2 2 0 0 1 2-2h9"/>',
  'pin': '<path d="M12 21s7-6.2 7-11a7 7 0 1 0-14 0c0 4.8 7 11 7 11z"/><circle cx="12" cy="10" r="2.5"/>',
  'clock': '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  'card': '<rect x="2.5" y="5" width="19" height="14" rx="2.5"/><path d="M2.5 10h19M6 15h4"/>',
  'pix': '<path d="M12 3l9 9-9 9-9-9z"/><path d="M8.5 12l3.5-3.5 3.5 3.5-3.5 3.5z"/>',
  'cash': '<rect x="2.5" y="6" width="19" height="12" rx="2"/><circle cx="12" cy="12" r="2.6"/><path d="M6 9v.01M18 15v.01"/>',
  'wa': '<path d="M20 11.5a8 8 0 0 1-11.8 7L4 20l1.5-4.1A8 8 0 1 1 20 11.5z"/><path d="M9 8.5c0 3.5 3 6.5 6.5 6.5l1-1.6-2-1-1 .8a4 4 0 0 1-2-2l.8-1-1-2z"/>',
  'cal': '<rect x="3.5" y="5" width="17" height="15" rx="2.5"/><path d="M3.5 10h17M8 3v4M16 3v4"/>',
  'lock': '<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  'trash': '<path d="M4 7h16M9 7V4h6v3M6.5 7l1 13h9l1-13"/>',
  'plus': '<path d="M12 5v14M5 12h14"/>',
  'out': '<path d="M9 4H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h4M15 8l4 4-4 4M19 12H9"/>',
  'spark': '<path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z"/>',
  'drop': '<path d="M12 3c4 5 7 8.2 7 12a7 7 0 0 1-14 0c0-3.8 3-7 7-12z"/>',
  'mail': '<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M3.5 7l8.5 6 8.5-6"/>',
  'doc': '<path d="M7 3h7l5 5v13H7z"/><path d="M14 3v5h5M10 13h6M10 17h6"/>',
  'map': '<path d="M9 4.5L3.5 6.5v13L9 17.5l6 2 5.5-2v-13L15 6.5z"/><path d="M9 4.5v13M15 6.5v13"/>',
  'image': '<rect x="3" y="4.5" width="18" height="15" rx="2.5"/><circle cx="8.5" cy="10" r="1.7"/><path d="M21 15.5l-4.8-4.8L7 19.5"/>',
  'pano': '<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="9" ry="3.6"/><ellipse cx="12" cy="12" rx="3.6" ry="9"/>',
  'route': '<path d="M12 3l9 9-9 9-9-9z"/><path d="M9.5 14v-2.5a1 1 0 0 1 1-1h4M13 8.5l2 2-2 2"/>',
};

/// Ícone de linha (mesmo traço do site). A cor padrão é a do texto ao redor.
class Ic extends StatelessWidget {
  final String nome;
  final double size;
  final Color? color;
  final double stroke;
  const Ic(this.nome, {super.key, this.size = 20, this.color, this.stroke = 1.9});

  @override
  Widget build(BuildContext context) {
    final cor = color ?? DefaultTextStyle.of(context).style.color ?? context.c.text;
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" fill="none" stroke="currentColor" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">${_ic[nome] ?? ''}</svg>',
      width: size,
      height: size,
      theme: SvgTheme(currentColor: cor),
      excludeFromSemantics: true,
    );
  }
}

/// Pino do mapa (o mesmo do site).
const pinSvg =
    '<svg viewBox="0 0 34 42" xmlns="http://www.w3.org/2000/svg"><path d="M17 40.5S30.5 27.6 30.5 16a13.5 13.5 0 1 0-27 0c0 11.6 13.5 24.5 13.5 24.5z" fill="currentColor" stroke="#fff" stroke-width="2"/><circle cx="17" cy="16" r="5.2" fill="#fff"/></svg>';

/// Logotipo: o carro (cabeçalho) ou o completo (tela de login), na versão clara ou escura.
class Logo extends StatelessWidget {
  final bool completo;
  final double? height, width;
  const Logo({super.key, this.completo = false, this.height, this.width});
  @override
  Widget build(BuildContext context) {
    final dark = context.c.dark;
    final f = completo
        ? (dark ? 'logo-completo-escuro.webp' : 'logo-completo-claro.webp')
        : (dark ? 'logo-carro-escuro.webp' : 'logo-carro-claro.webp');
    return Image.asset('assets/img/$f', height: height, width: width, fit: BoxFit.contain, gaplessPlayback: true);
  }
}
