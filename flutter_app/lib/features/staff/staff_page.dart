import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/app_store.dart';
import '../../state/auth_controller.dart';
import '../../state/theme_controller.dart';
import '../../widgets/common.dart';
import '../bookings/bookings_page.dart';

/// Nome que fica no histórico: o do colaborador ("Eziel") ou "Administrador".
String actorName(Profile p) => p.isAdmin ? 'Administrador' : p.name.split(' ').first;

/// Área do colaborador: busca a lavagem pelo código e atualiza o andamento.
class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  final _code = TextEditingController();
  String? _id;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _search(AppStore store) {
    final raw = _code.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _id = null;
        _error = 'Digite o código da lavagem.';
      });
      return;
    }
    final b = store.bookingByCode(raw.toUpperCase().startsWith('CW-') ? raw : 'CW-$raw');
    setState(() {
      _id = b?.id;
      _error = b == null ? 'Código não encontrado. Confira e tente de novo.' : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final me = context.watch<AuthController>().profile!;
    final t = Theme.of(context);
    final today = dayKey(DateTime.now());
    final todays = store.bookings.where((b) => b.date == today && !b.canceled).toList()..sort((a, b) => a.time.compareTo(b.time));
    final selected = _id == null ? null : store.bookingById(_id!);
    return Scaffold(
      appBar: AppBar(
        title: Text('Olá, ${actorName(me)}'),
        actions: [AppMenu(onTheme: context.read<ThemeController>().set, onLogout: () => context.read<AuthController>().signOut())],
      ),
      body: RefreshIndicator(
        onRefresh: () => store.refresh(),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Código da lavagem', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _search(store),
                decoration: InputDecoration(labelText: 'Ex.: CW-7K2QX', errorText: _error),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(100, 56)),
                onPressed: () => _search(store),
                child: const Text('Buscar'),
              ),
            ),
          ]),
          if (store.error != null) ...[const SizedBox(height: 12), ErrorBanner(store.error!)],
          const SizedBox(height: 16),
          if (selected != null) StaffBookingPanel(selected, actor: actorName(me)),
          if (selected == null) ...[
            Text('Hoje (${dayBr(today)})', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (todays.isEmpty)
              const SizedBox(height: 220, child: EmptyState(icon: Icons.event_busy_outlined, title: 'Nenhuma lavagem hoje', text: 'Os agendamentos de hoje aparecem aqui.'))
            else
              for (final b in todays)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BookingCard(b, showClient: true, onTap: () => setState(() => _id = b.id)),
                ),
          ],
        ]),
      ),
    );
  }
}

/// Lavagem encontrada: dados e botões de andamento (usado pelo colaborador e pelo admin).
class StaffBookingPanel extends StatefulWidget {
  const StaffBookingPanel(this.b, {super.key, required this.actor});
  final Booking b;
  final String actor;

  @override
  State<StaffBookingPanel> createState() => _StaffBookingPanelState();
}

class _StaffBookingPanelState extends State<StaffBookingPanel> {
  final _problem = TextEditingController();
  bool _askProblem = false;
  bool _busy = false;

  @override
  void dispose() {
    _problem.dispose();
    super.dispose();
  }

  Future<void> _set(String status, {String note = ''}) async {
    final store = context.read<AppStore>();
    final b = widget.b;
    if (b.canceled) return;
    if (b.status == status) {
      showSnack(context, 'Esse já é o status atual');
      return;
    }
    setState(() => _busy = true);
    try {
      await store.repo.updateStatus(b, status, by: widget.actor, note: note);
      await store.refresh();
      if (mounted) {
        setState(() => _askProblem = false);
        _problem.clear();
        showSnack(context, 'Status atualizado: $status');
      }
    } on AppFailure catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final b = widget.b;
    final svc = store.serviceById(b.serviceId);
    final veh = store.vehicleById(b.vehicleId);
    final client = store.clientById(b.userId);
    final t = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Text(b.code, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              const Spacer(),
              StatusChip(b.status),
            ]),
            const SizedBox(height: 8),
            InfoRow('Cliente', client?.displayName ?? '—'),
            InfoRow('Serviço', svc?.name ?? '—'),
            InfoRow('Veículo', veh == null ? '—' : '${veh.title} · ${veh.plate}'),
            InfoRow('Quando', '${dayBr(b.date)} às ${b.time} · ${b.unitId}'),
            InfoRow('Pagamento', '${Pay.label(b.pay)} · ${b.paid ? 'pago' : 'a receber'}'),
            if (b.note.isNotEmpty) InfoRow('Observação', b.note),
            if (b.preferredStaff.isNotEmpty) InfoRow('Preferência', b.preferredStaff),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      if (b.canceled)
        const ErrorBanner('Este agendamento foi cancelado.')
      else ...[
        Text('Andamento', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in [Status.starting, Status.washing, Status.done])
            ChoiceChip(label: Text(s), selected: b.status == s, onSelected: _busy ? null : (_) => _set(s)),
          ChoiceChip(
            avatar: const Icon(Icons.warning_amber, size: 18),
            label: const Text(Status.problem),
            selected: b.status == Status.problem || _askProblem,
            onSelected: _busy ? null : (_) => setState(() => _askProblem = !_askProblem),
          ),
        ]),
        if (_askProblem) ...[
          const SizedBox(height: 12),
          TextField(controller: _problem, maxLines: 3, decoration: const InputDecoration(labelText: 'Descreva o problema')),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _busy
                ? null
                : () {
                    final txt = _problem.text.trim();
                    if (txt.isEmpty) {
                      showSnack(context, 'Descreva o problema antes de salvar.');
                      return;
                    }
                    _set(Status.problem, note: txt);
                  },
            child: const Text('Registrar problema'),
          ),
        ],
        if (b.pay == Pay.pix && !b.paid) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    await store.repo.confirmPix(b, by: widget.actor);
                    await store.refresh();
                    if (context.mounted) showSnack(context, 'Pagamento Pix confirmado');
                  },
            icon: const Icon(Icons.pix),
            label: const Text('Confirmar Pix recebido'),
          ),
        ],
      ],
    ]);
  }
}
