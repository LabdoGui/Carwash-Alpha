import 'package:material_ui/material_ui.dart';

import 'config.dart';

/// Cores do site (css/estilo.css), em modo claro e escuro.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF1D4ED8),
    brightness: brightness,
  ).copyWith(
    primary: dark ? const Color(0xFF2563EB) : const Color(0xFF1D4ED8),
    onPrimary: Colors.white,
    surface: dark ? const Color(0xFF1E293B) : Colors.white,
    onSurface: dark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
    outline: dark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
    outlineVariant: dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
    error: dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
  );
  final radius = BorderRadius.circular(12);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.outlineVariant)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF0F172A) : Colors.white,
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.outline)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.outline)),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.primary, width: 2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: BorderSide(color: scheme.outline),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: dark ? const Color(0xFF1E3A8A) : const Color(0xFFDBEAFE),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: radius)),
  );
}

/// Cor de fundo e de texto de cada status (mesma ideia das etiquetas do site).
({Color bg, Color fg}) statusColors(String status, Brightness b) {
  final dark = b == Brightness.dark;
  switch (status) {
    case Status.done:
      return (bg: dark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7), fg: dark ? const Color(0xFF4ADE80) : const Color(0xFF15803D));
    case Status.problem:
      return (bg: dark ? const Color(0xFF422006) : const Color(0xFFFEF3C7), fg: dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309));
    case Status.canceled:
      return (bg: dark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2), fg: dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C));
    case Status.waiting:
      return (bg: dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0), fg: dark ? const Color(0xFFCBD5E1) : const Color(0xFF334155));
    default: // Iniciando, Em Lavagem
      return (bg: dark ? const Color(0xFF1E3A8A) : const Color(0xFFDBEAFE), fg: dark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8));
  }
}
