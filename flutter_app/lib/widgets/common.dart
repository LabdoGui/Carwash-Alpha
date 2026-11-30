import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Etiqueta colorida do status da lavagem.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final c = statusColors(status, Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(99)),
      child: Text(status, style: TextStyle(color: c.fg, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

/// Tela vazia com uma chamada para ação (nada de "nenhum item" solto).
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.text, this.action});
  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 48, color: t.colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(text!, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      ),
    );
  }
}

/// Aviso de erro dentro da tela.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = statusColors('Cancelado', Theme.of(context).brightness);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(Icons.error_outline, color: c.fg, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: TextStyle(color: c.fg, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// Linha "rótulo: valor" dos resumos.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 110, child: Text(label, style: TextStyle(color: t.colorScheme.onSurfaceVariant))),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Pergunta antes de uma ação que não dá para desfazer. O botão diz o que vai acontecer.
Future<bool> confirmAction(BuildContext context, {required String title, required String text, required String action}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Menu de tema (claro, escuro, automático) e sair.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key, required this.onTheme, required this.onLogout});
  final ValueChanged<ThemeMode> onTheme;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      icon: const Icon(Icons.more_vert),
      onSelected: (v) {
        switch (v) {
          case 'light':
            onTheme(ThemeMode.light);
          case 'dark':
            onTheme(ThemeMode.dark);
          case 'system':
            onTheme(ThemeMode.system);
          case 'logout':
            onLogout();
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'light', child: Text('Tema claro')),
        PopupMenuItem(value: 'dark', child: Text('Tema escuro')),
        PopupMenuItem(value: 'system', child: Text('Tema do aparelho')),
        PopupMenuDivider(),
        PopupMenuItem(value: 'logout', child: Text('Sair da conta')),
      ],
    );
  }
}
