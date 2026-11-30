import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/validators.dart';
import '../../widgets/common.dart';

/// Moldura das telas de entrada: logo, título e conteúdo centralizado (cabe no celular e no computador).
class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.title, this.subtitle, required this.children, this.showBack = false});
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    return Scaffold(
      appBar: showBack ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Image.asset(
                  dark ? 'assets/logo-completo-escuro.webp' : 'assets/logo-completo-claro.webp',
                  height: 120,
                  semanticLabel: 'Carwash',
                ),
                const SizedBox(height: 20),
                Text(title, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                ],
                const SizedBox(height: 20),
                ...children,
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Campo de senha com botão de mostrar/ocultar.
class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, this.label = 'Senha', this.onChanged, this.validator});
  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hide = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hide,
        onChanged: widget.onChanged,
        validator: widget.validator,
        autofillHints: const [AutofillHints.password],
        decoration: InputDecoration(
          labelText: widget.label,
          suffixIcon: IconButton(
            tooltip: _hide ? 'Mostrar senha' : 'Ocultar senha',
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _hide = !_hide),
          ),
        ),
      );
}

/// Lista de regras da senha que vai ficando verde conforme a pessoa digita.
class PasswordRules extends StatelessWidget {
  const PasswordRules(this.password, {super.key});
  final String password;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (text, ok) in passwordRules.map((r) => (r.$1, r.$2(password))))
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(children: [
              Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked, size: 16, color: ok ? Colors.green : t.colorScheme.outline),
              const SizedBox(width: 6),
              Text(text, style: t.textTheme.bodySmall?.copyWith(color: ok ? null : t.colorScheme.onSurfaceVariant)),
            ]),
          ),
      ],
    );
  }
}

/// Aplica uma máscara (celular, placa) enquanto a pessoa digita.
class MaskFormatter extends TextInputFormatter {
  MaskFormatter(this.mask);
  final String Function(String) mask;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    final m = mask(next.text);
    return TextEditingValue(text: m, selection: TextSelection.collapsed(offset: m.length));
  }
}

/// Janela com as regras e política de uso.
Future<void> showTerms(BuildContext context, List<(String, String)> sections) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Regras e política de uso do app'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (h, b) in sections) ...[
                Text(h, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(b),
                const SizedBox(height: 12),
              ],
            ]),
          ),
        ),
        actions: [FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(0, 44)), onPressed: () => Navigator.pop(c), child: const Text('Entendi'))],
      ),
    );

/// Mostra o erro do servidor dentro do formulário, sem culpar nenhum campo.
Widget? formError(String? msg) => msg == null ? null : ErrorBanner(msg);
