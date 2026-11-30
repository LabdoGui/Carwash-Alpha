import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../widgets/common.dart';

/// Aba "Agendamentos" do cliente: os próximos primeiro, depois o histórico.
class BookingsTab extends StatelessWidget {
  const BookingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final active = store.bookings.where((b) => b.status != Status.done && !b.canceled).toList()
      ..sort((a, b) => '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}'));
    final past = store.bookings.where((b) => b.status == Status.done || b.canceled).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Meus agendamentos')),
      body: RefreshIndicator(
        onRefresh: () => store.refresh(),
        child: store.bookings.isEmpty
            ? ListView(children: [
                SizedBox(
                  height: 420,
                  child: EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'Você ainda não tem agendamentos',
                    text: 'Escolha o serviço, a unidade e o horário em poucos toques.',
                    action: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                      onPressed: () => context.push('/book'),
                      child: const Text('Agendar lavagem'),
                    ),
                  ),
                ),
              ])
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                if (active.isNotEmpty) ...[
                  const _Section('Próximos'),
                  for (final b in active) Padding(padding: const EdgeInsets.only(bottom: 10), child: BookingCard(b)),
                ],
                if (past.isNotEmpty) ...[
                  const _Section('Histórico'),
                  for (final b in past) Padding(padding: const EdgeInsets.only(bottom: 10), child: BookingCard(b)),
                ],
              ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
      );
}

/// Cartão resumido de um agendamento. [onTap] padrão abre o detalhe.
class BookingCard extends StatelessWidget {
  const BookingCard(this.b, {super.key, this.onTap, this.showClient = false});
  final Booking b;
  final VoidCallback? onTap;
  final bool showClient;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final t = Theme.of(context);
    final svc = store.serviceById(b.serviceId);
    final veh = store.vehicleById(b.vehicleId);
    final client = showClient ? store.clientById(b.userId) : null;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap ?? () => context.push('/booking/${b.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(svc?.name ?? 'Serviço', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              StatusChip(b.status),
            ]),
            const SizedBox(height: 6),
            Text('${dayBr(b.date)} às ${b.time} · ${b.unitId}', style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
            if (veh != null) Text('${veh.title} · ${veh.plate}', style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
            if (client != null) Text('Cliente: ${client.displayName}', style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(children: [
              Text(b.code, style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1)),
              const Spacer(),
              Text(money(b.price), style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Text(b.paid ? 'pago' : 'a receber', style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 12)),
            ]),
          ]),
        ),
      ),
    );
  }
}
