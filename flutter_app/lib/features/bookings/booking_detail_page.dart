import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/app_store.dart';
import '../../widgets/common.dart';
import '../../widgets/slot_picker.dart';

/// Detalhe do agendamento: código (com QR) para mostrar ao colaborador, andamento e ações.
class BookingDetailPage extends StatelessWidget {
  const BookingDetailPage({super.key, required this.bookingId, this.justCreated = false});
  final String bookingId;
  final bool justCreated;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final b = store.bookingById(bookingId);
    final t = Theme.of(context);
    if (b == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.search_off, title: 'Agendamento não encontrado', text: 'Volte e atualize a lista.'),
      );
    }
    final svc = store.serviceById(b.serviceId);
    final veh = store.vehicleById(b.vehicleId);
    return Scaffold(
      appBar: AppBar(title: Text(justCreated ? 'Agendamento confirmado' : 'Agendamento')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        if (justCreated) ...[
          Card(
            color: statusColors(Status.done, t.brightness).bg,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.check_circle, color: statusColors(Status.done, t.brightness).fg),
                const SizedBox(width: 10),
                const Expanded(child: Text('Tudo certo! Apresente o código abaixo ao colaborador na chegada.', style: TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text('Código da lavagem', style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text(b.code, style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 2)),
              const SizedBox(height: 12),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(8),
                child: QrImageView(data: b.code, size: 150, semanticsLabel: 'QR Code do agendamento ${b.code}'),
              ),
              const SizedBox(height: 12),
              StatusChip(b.status),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              InfoRow('Serviço', svc?.name ?? '—'),
              InfoRow('Veículo', veh == null ? '—' : '${veh.title} · ${veh.plate}'),
              InfoRow('Unidade', b.unitId),
              InfoRow('Data e hora', '${dayBr(b.date)} às ${b.time}'),
              InfoRow('Valor', money(b.price)),
              InfoRow('Pagamento', '${Pay.label(b.pay)} · ${b.paid ? 'pago' : 'a receber'}'),
              if (b.note.isNotEmpty) InfoRow('Observação', b.note),
              if (b.preferredStaff.isNotEmpty) InfoRow('Preferência', b.preferredStaff),
              if ((b.staff ?? '').isNotEmpty) InfoRow('Colaborador', b.staff!),
              if ((b.problem ?? '').isNotEmpty) InfoRow('Problema', b.problem!),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        if (b.log.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Andamento', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final e in b.log.reversed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.circle, size: 10, color: t.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(e.status, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${dateTimeBr(e.at)} · ${e.by}${e.note.isEmpty ? '' : ' · ${e.note}'}',
                              style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 12)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 16),
        if (b.editable) ...[
          OutlinedButton.icon(
            onPressed: () => context.push('/booking/${b.id}/reschedule'),
            icon: const Icon(Icons.event_repeat),
            label: const Text('Reagendar'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: t.colorScheme.error),
            onPressed: () => _cancel(context, b),
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancelar agendamento'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () => _complain(context, b),
          icon: const Icon(Icons.report_outlined),
          label: const Text('Registrar reclamação'),
        ),
      ]),
    );
  }

  Future<void> _cancel(BuildContext context, Booking b) async {
    final store = context.read<AppStore>();
    final refund = b.paid && b.pay == Pay.pix;
    final ok = await confirmAction(
      context,
      title: 'Cancelar este agendamento?',
      text: refund
          ? 'O horário será liberado e um pedido de estorno do Pix será aberto.'
          : 'O horário ${b.time} do dia ${dayBr(b.date)} será liberado.',
      action: 'Cancelar agendamento',
    );
    if (!ok) return;
    try {
      await store.repo.cancelBooking(b);
      await store.refresh();
      if (context.mounted) showSnack(context, refund ? 'Agendamento cancelado. Pedido de estorno aberto.' : 'Agendamento cancelado. O horário foi liberado.');
    } on AppFailure catch (e) {
      if (context.mounted) showSnack(context, e.message);
    }
  }

  Future<void> _complain(BuildContext context, Booking b) async {
    final store = context.read<AppStore>();
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Registrar reclamação'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'O que aconteceu?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Voltar')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('Enviar reclamação'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null || text.isEmpty) return;
    try {
      await store.repo.addRequest(userId: b.userId, bookingId: b.id, type: 'Reclamação', text: text);
      if (context.mounted) showSnack(context, 'Reclamação registrada. A equipe vai analisar.');
    } on AppFailure catch (e) {
      if (context.mounted) showSnack(context, e.message);
    }
  }
}

/// Troca o dia e o horário de um agendamento "Aguardando" (na mesma unidade).
class ReschedulePage extends StatefulWidget {
  const ReschedulePage({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<ReschedulePage> createState() => _ReschedulePageState();
}

class _ReschedulePageState extends State<ReschedulePage> {
  String? _date;
  String? _time;
  bool _busy = false;

  Future<void> _save(Booking b) async {
    final store = context.read<AppStore>();
    setState(() => _busy = true);
    try {
      await store.repo.reschedule(b, unitId: b.unitId, date: _date!, time: _time!);
      await store.refresh();
      if (!mounted) return;
      showSnack(context, 'Agendamento reagendado.');
      context.pop();
    } on AppFailure catch (e) {
      await store.refresh();
      if (mounted) {
        showSnack(context, e.message);
        setState(() {
          _time = null;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final b = store.bookingById(widget.bookingId);
    if (b == null || !b.editable) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.lock_outline, title: 'Não é possível reagendar', text: 'Só dá para reagendar enquanto a lavagem está “Aguardando”.'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Reagendar')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${b.unitId} · hoje está marcado para ${dayBr(b.date)} às ${b.time}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        SlotPicker(
          unitId: b.unitId,
          taken: store.taken,
          date: _date,
          time: _time,
          onDate: (d) => setState(() {
            _date = d;
            _time = null;
          }),
          onTime: (t) => setState(() => _time = t),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _date == null || _time == null || _busy ? null : () => _save(b),
          child: const Text('Confirmar novo horário'),
        ),
      ]),
    );
  }
}
