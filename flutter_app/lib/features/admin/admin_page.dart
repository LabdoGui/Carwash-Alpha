import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../state/auth_controller.dart';
import '../../state/theme_controller.dart';
import '../../widgets/common.dart';
import '../bookings/bookings_page.dart';
import '../staff/staff_page.dart';
import 'admin_stats.dart';

/// Painel do administrador: indicadores, agendamentos, clientes e solicitações.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Painel administrativo'),
          actions: [
            IconButton(tooltip: 'Atualizar', icon: const Icon(Icons.refresh), onPressed: () => store.refresh(showLoading: true)),
            AppMenu(onTheme: context.read<ThemeController>().set, onLogout: () => context.read<AuthController>().signOut()),
          ],
          bottom: const TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            Tab(text: 'Painel'),
            Tab(text: 'Agendamentos'),
            Tab(text: 'Clientes'),
            Tab(text: 'Solicitações'),
          ]),
        ),
        body: Column(children: [
          if (store.error != null) Padding(padding: const EdgeInsets.all(12), child: ErrorBanner(store.error!)),
          const Expanded(child: TabBarView(children: [_Dashboard(), _BookingsList(), _Clients(), _Requests()])),
        ]),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = computeStats(store.bookings, DateTime.now());
    final t = Theme.of(context);
    final maxUnit = s.byUnit.values.fold(1, (a, b) => a > b ? a : b);
    return RefreshIndicator(
      onRefresh: () => store.refresh(),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Hoje · ${dayBr(dayKey(DateTime.now()))}', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            _Stat('Lavagens hoje', '${s.today}', Icons.today),
            _Stat('Em andamento', '${s.inProgress}', Icons.local_car_wash),
            _Stat('Com problema', '${s.problems}', Icons.warning_amber),
            _Stat('Recebido no mês', money(s.revenueMonth), Icons.payments_outlined),
          ],
        ),
        const SizedBox(height: 10),
        _Stat('A receber', money(s.receivable), Icons.hourglass_bottom, wide: true),
        const SizedBox(height: 22),
        Text('Por status', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in s.byStatus.entries)
            Chip(avatar: CircleAvatar(child: Text('${e.value}', style: const TextStyle(fontSize: 11))), label: Text(e.key)),
        ]),
        const SizedBox(height: 22),
        Text('Agendamentos por unidade', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (s.byUnit.isEmpty)
          Text('Ainda não há agendamentos.', style: TextStyle(color: t.colorScheme.onSurfaceVariant))
        else
          for (final e in s.byUnit.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(e.key)), Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w800))]),
                const SizedBox(height: 4),
                ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: e.value / maxUnit, minHeight: 8)),
              ]),
            ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon, {this.wide = false});
  final String label;
  final String value;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(icon, color: t.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900))),
              Text(label, style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
    return wide ? SizedBox(height: 76, child: card) : card;
  }
}

class _BookingsList extends StatefulWidget {
  const _BookingsList();

  @override
  State<_BookingsList> createState() => _BookingsListState();
}

class _BookingsListState extends State<_BookingsList> {
  final _q = TextEditingController();
  String _status = '';
  String _unit = '';
  int _limit = 20;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  bool _match(AppStore store, Booking b) {
    if (_status.isNotEmpty && b.status != _status) return false;
    if (_unit.isNotEmpty && b.unitId != _unit) return false;
    final q = _q.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    final c = store.clientById(b.userId);
    final v = store.vehicleById(b.vehicleId);
    return [b.code, c?.name ?? '', c?.email ?? '', v?.plate ?? '', v?.model ?? ''].any((x) => x.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.bookings.where((b) => _match(store, b)).toList()
      ..sort((a, b) => '${b.date} ${b.time}'.compareTo('${a.date} ${a.time}'));
    return RefreshIndicator(
      onRefresh: () => store.refresh(),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _q,
          onChanged: (_) => setState(() => _limit = 20),
          decoration: const InputDecoration(labelText: 'Buscar por código, cliente, e-mail ou placa', prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [const DropdownMenuItem(value: '', child: Text('Todos')), for (final s in Status.all) DropdownMenuItem(value: s, child: Text(s))],
              onChanged: (v) => setState(() {
                _status = v ?? '';
                _limit = 20;
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _unit,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Unidade'),
              items: [const DropdownMenuItem(value: '', child: Text('Todas')), for (final u in store.units) DropdownMenuItem(value: u.id, child: Text(u.id, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() {
                _unit = v ?? '';
                _limit = 20;
              }),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        if (list.isEmpty)
          const SizedBox(height: 240, child: EmptyState(icon: Icons.search_off, title: 'Nenhum agendamento encontrado', text: 'Mude a busca ou limpe os filtros.'))
        else ...[
          for (final b in list.take(_limit))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BookingCard(b, showClient: true, onTap: () => _open(context, b.id)),
            ),
          if (list.length > _limit)
            OutlinedButton(onPressed: () => setState(() => _limit += 20), child: Text('Ver mais (${list.length - _limit})')),
        ],
      ]),
    );
  }

  void _open(BuildContext context, String id) {
    final store = context.read<AppStore>();
    final me = context.read<AuthController>().profile!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: store,
        child: Consumer<AppStore>(
          builder: (c, s, _) {
            final b = s.bookingById(id);
            return b == null
                ? const SizedBox(height: 200, child: EmptyState(icon: Icons.search_off, title: 'Agendamento não encontrado'))
                : SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(c).viewInsets.bottom + 24),
                    child: StaffBookingPanel(b, actor: actorName(me)),
                  );
          },
        ),
      ),
    );
  }
}

class _Clients extends StatelessWidget {
  const _Clients();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    if (store.clients.isEmpty) {
      return const EmptyState(icon: Icons.people_outline, title: 'Nenhum cliente ainda', text: 'Os clientes aparecem aqui depois do cadastro.');
    }
    return RefreshIndicator(
      onRefresh: () => store.refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: store.clients.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final c = store.clients[i];
          final n = store.bookings.where((b) => b.userId == c.id && !b.canceled).length;
          return Card(
            child: ListTile(
              title: Text(c.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${c.email}\n${c.phone}'),
              isThreeLine: true,
              trailing: Text('$n lavagens'),
            ),
          );
        },
      ),
    );
  }
}

class _Requests extends StatelessWidget {
  const _Requests();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    if (store.requests.isEmpty) {
      return const EmptyState(icon: Icons.inbox_outlined, title: 'Nenhuma solicitação', text: 'Reclamações e pedidos de estorno aparecem aqui.');
    }
    return RefreshIndicator(
      onRefresh: () => store.refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: store.requests.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final r = store.requests[i];
          final client = store.clientById(r.userId);
          final b = r.bookingId == null ? null : store.bookingById(r.bookingId!);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(r.type, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text(r.status, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                ]),
                const SizedBox(height: 4),
                Text('${client?.displayName ?? 'Cliente'}${b == null ? '' : ' · ${b.code}'} · ${dateTimeBr(r.createdAt)}',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
                if (r.text.isNotEmpty) ...[const SizedBox(height: 6), Text(r.text)],
              ]),
            ),
          );
        },
      ),
    );
  }
}
