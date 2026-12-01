// Carwash — lib/tema.dart
// Todo o visual: cores do modo claro e escuro (as mesmas do site), fontes e sombras.
import 'package:material_ui/material_ui.dart';

/// Cores do app (iguais às variáveis --bg, --surface, --primary... do site).
@immutable
class Cores extends ThemeExtension<Cores> {
  final Color bg, surface, surface2, text, muted, border, borderStrong;
  final Color primary, primaryHover, primaryInk, primarySoft, link;
  final Color ok, okSoft, warn, warnSoft, info, infoSoft, bad, badSoft, ring;
  final List<BoxShadow> shadow;
  final bool dark;
  const Cores({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.text,
    required this.muted,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.primaryHover,
    required this.primaryInk,
    required this.primarySoft,
    required this.link,
    required this.ok,
    required this.okSoft,
    required this.warn,
    required this.warnSoft,
    required this.info,
    required this.infoSoft,
    required this.bad,
    required this.badSoft,
    required this.ring,
    required this.shadow,
    required this.dark,
  });

  static const claro = Cores(
    bg: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF1F5F9),
    text: Color(0xFF0F172A),
    muted: Color(0xFF475569),
    border: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    primary: Color(0xFF1D4ED8),
    primaryHover: Color(0xFF1E40AF),
    primaryInk: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFDBEAFE),
    link: Color(0xFF1D4ED8),
    ok: Color(0xFF15803D),
    okSoft: Color(0xFFDCFCE7),
    warn: Color(0xFFB45309),
    warnSoft: Color(0xFFFEF3C7),
    info: Color(0xFF1D4ED8),
    infoSoft: Color(0xFFDBEAFE),
    bad: Color(0xFFB91C1C),
    badSoft: Color(0xFFFEE2E2),
    ring: Color(0x592563EB),
    shadow: [
      BoxShadow(color: Color(0x0F0F172A), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x0F0F172A), offset: Offset(0, 8), blurRadius: 24),
    ],
    dark: false,
  );

  static const escuro = Cores(
    bg: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    surface2: Color(0xFF172033),
    text: Color(0xFFF1F5F9),
    muted: Color(0xFFA3B1C6),
    border: Color(0xFF334155),
    borderStrong: Color(0xFF475569),
    primary: Color(0xFF2563EB),
    primaryHover: Color(0xFF3B82F6),
    primaryInk: Color(0xFFFFFFFF),
    primarySoft: Color(0xFF1E3A8A),
    link: Color(0xFF7DB1FF),
    ok: Color(0xFF4ADE80),
    okSoft: Color(0xFF14532D),
    warn: Color(0xFFFBBF24),
    warnSoft: Color(0xFF422006),
    info: Color(0xFF93C5FD),
    infoSoft: Color(0xFF1E3A8A),
    bad: Color(0xFFF87171),
    badSoft: Color(0xFF450A0A),
    ring: Color(0x7360A5FA),
    shadow: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x59000000), offset: Offset(0, 8), blurRadius: 24),
    ],
    dark: true,
  );

  /// Fundo dos campos de texto (no escuro, um pouco mais claro que o fundo).
  Color get inputBg => dark ? surface2 : bg;

  /// Cor do texto e da borda conforme o status (ok, info, bad, warn).
  Color st(String cls) => switch (cls) {
    'ok' => ok,
    'info' => info,
    'bad' => bad,
    _ => warn,
  };
  Color stSoft(String cls) => switch (cls) {
    'ok' => okSoft,
    'info' => infoSoft,
    'bad' => badSoft,
    _ => warnSoft,
  };

  @override
  Cores copyWith() => this;
  @override
  Cores lerp(ThemeExtension<Cores>? other, double t) => t < 0.5 ? this : (other as Cores? ?? this);
}

extension CoresDoContexto on BuildContext {
  Cores get c => Theme.of(this).extension<Cores>()!;
}

/// Fonte monoespaçada (placas e códigos).
const fonteMono = ['JetBrainsMono', 'monospace'];

ThemeData temaCarwash(Cores c) {
  // Inter é a primeira fonte da lista do site (font-family: Inter, 'Segoe UI', Roboto...)
  final base = ThemeData(brightness: c.dark ? Brightness.dark : Brightness.light, useMaterial3: true, fontFamily: 'Inter');
  // o site não usa espaçamento extra entre letras (o Material 3 usa): zera em todos os estilos
  final t0 = base.textTheme.apply(bodyColor: c.text, displayColor: c.text);
  TextStyle? z(TextStyle? s) => s?.copyWith(letterSpacing: 0);
  final txt = t0.copyWith(
    displayLarge: z(t0.displayLarge),
    displayMedium: z(t0.displayMedium),
    displaySmall: z(t0.displaySmall),
    headlineLarge: z(t0.headlineLarge),
    headlineMedium: z(t0.headlineMedium),
    headlineSmall: z(t0.headlineSmall),
    titleLarge: z(t0.titleLarge),
    titleMedium: z(t0.titleMedium),
    titleSmall: z(t0.titleSmall),
    bodyLarge: z(t0.bodyLarge)?.copyWith(height: 1.45),
    bodySmall: z(t0.bodySmall),
    labelLarge: z(t0.labelLarge),
    labelMedium: z(t0.labelMedium),
    labelSmall: z(t0.labelSmall),
  );
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.surface,
    colorScheme: base.colorScheme.copyWith(
      primary: c.primary,
      onPrimary: c.primaryInk,
      surface: c.surface,
      onSurface: c.text,
      error: c.bad,
      outline: c.borderStrong,
    ),
    textTheme: txt.copyWith(bodyMedium: t0.bodyMedium?.copyWith(fontSize: 16, height: 1.45, color: c.text, letterSpacing: 0)),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primary.withValues(alpha: .3),
      selectionHandleColor: c.primary,
    ),
    dividerColor: c.border,
    splashFactory: InkRipple.splashFactory,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.text, borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(color: c.bg, fontWeight: FontWeight.w700, fontSize: 12.5),
    ),
    scrollbarTheme: ScrollbarThemeData(thumbColor: WidgetStatePropertyAll(c.borderStrong)),
    extensions: [c],
  );
}
