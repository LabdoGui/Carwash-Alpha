import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/pix.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/app_store.dart';
import '../../state/auth_controller.dart';
import '../../state/booking_draft.dart';
import '../../widgets/common.dart';
import '../../widgets/slot_picker.dart';
import '../units/units_page.dart';
import '../vehicles/vehicles_page.dart';

/// Agendar em 5 passos: veículo, serviço, unidade, dia e horário, pagamento.
/// Ao escolher o horário ele fica reservado por 15 minutos para quem está pagando.
class BookingFlowPage extends StatefulWidget {
  const BookingFlowPage({super.key});

  @override
  State<BookingFlowPage> createState() => _BookingFlowPageState();
}

class _BookingFlowPageState extends State<BookingFlowPage> {
  static const _titles = ['Veículo', 'Serviço', 'Unidade', 'Dia e horário', 'Pagamento'];
  int _step = 0;
  bool _pixView = false;
  bool _busy = false;
  String? _error;
  String? _txid;
  late final AppStore _store;
  late final String _userId;

  @override
  void initState() {
    super.initState();
    _store = context.read<AppStore>();
    _userId = context.read<AuthController>().profile!.id;
    _store.refresh(); // horários ocupados sempre atualizados
  }

  @override
  void dispose() {
    // saiu sem agendar: libera a reserva do horário
    _store.repo.releaseHolds(_userId).catchError((_) {});
    super.dispose();
  }

  void _back() {
    if (_pixView) {
      setState(() => _pixView = false);
    } else if (_step == 0) {
      context.pop();
    } else {
      setState(() {
        _step--;
        _error = null;
      });
    }
  }

  Future<void> _next(BookingDraft d) async {
    setState(() => _error = null);
    if (_step == 3) {
      // reserva o horário enquanto a pessoa paga
      setState(() => _busy = true);
      try {
        await _store.refresh();
        if (_store.taken.any((x) => x.unitId == d.unitId && x.date == d.date && x.time == d.time)) {
          d.setTime(null);
          throw SlotTakenException();
        }
        await _store.repo.placeHold(userId: _userId, unitId: d.unitId!, date: d.date!, time: d.time!);
      } on AppFailure catch (e) {
        if (mounted) setState(() => _error = e.message);
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    if (mounted) setState(() => _step++);
  }

  Future<void> _confirm(BookingDraft d, ServiceItem svc) async {
    if (d.pay == Pay.pix && !_pixView) {
      setState(() {
        _txid = 'CW${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}';
        _pixView = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final b = await _store.repo.createBooking(NewBooking(
        userId: _userId,
        vehicleId: d.vehicleId!,
        serviceId: svc.id,
        unitId: d.unitId!,
        price: svc.price,
        date: d.date!,
        time: d.time!,
        pay: d.pay,
        paid: d.pay == Pay.pix && AppConfig.pixDemo, // Pix em demonstração: pagamento simulado
        note: d.note.trim(),
        preferredStaff: d.preferredStaff,
        pixTxid: d.pay == Pay.pix ? _txid : null,
      ));
      await _store.refresh();
      d.reset();
      if (mounted) context.go('/booking/${b.id}?new=1');
    } on SlotTakenException catch (e) {
      await _store.refresh();
      if (mounted) {
        d.setTime(null);
        setState(() {
          _error = e.message;
          _pixView = false;
          _step = 3;
        });
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<BookingDraft>();
    final store = context.watch<AppStore>();
    final vehicle = d.vehicleId == null ? null : store.vehicleById(d.vehicleId!);
    final svc = d.serviceId == null ? null : store.serviceById(d.serviceId!);

    final canNext = switch (_step) {
      0 => d.vehicleId != null,
      1 => d.serviceId != null,
      2 => d.unitId != null,
      3 => d.date != null && d.time != null,
      _ => true,
    };

    return PopScope(
      canPop: _step == 0 && !_pixView,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Voltar', onPressed: _back),
          title: Text(_pixView ? 'Pagar com Pix' : _titles[_step]),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(value: (_step + 1) / _titles.length, minHeight: 4),
          ),
        ),
        body: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
              if (store.loading && store.units.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
              if (_pixView && svc != null)
                _PixView(txid: _txid!, amount: svc.price)
              else
                switch (_step) {
                  0 => _VehicleStep(draft: d, store: store),
                  1 => _ServiceStep(draft: d, store: store, vehicle: vehicle),
                  2 => _UnitStep(draft: d, store: store),
                  3 => SlotPicker(
                      unitId: d.unitId!,
                      taken: store.taken,
                      date: d.date,
                      time: d.time,
                      onDate: d.setDate,
                      onTime: d.setTime,
                    ),
                  _ => _PayStep(draft: d, store: store, vehicle: vehicle, service: svc),
                },
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: !canNext || _busy ? null : (_step < 4 ? () => _next(d) : () => _confirm(d, svc!)),
                child: _busy
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(switch ((_step, _pixView, d.pay)) {
                        (< 4, _, _) => 'Continuar',
                        (_, true, _) => 'Já fiz o pagamento',
                        (_, _, Pay.pix) => 'Continuar para o Pix',
                        _ => 'Confirmar agendamento',
                      }),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _VehicleStep extends StatelessWidget {
  const _VehicleStep({required this.draft, required this.store});
  final BookingDraft draft;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    if (store.vehicles.isEmpty) {
      return SizedBox(
        height: 360,
        child: EmptyState(
          icon: Icons.directions_car_outlined,
          title: 'Cadastre seu veículo primeiro',
          text: 'Precisamos do modelo e da placa para o atendimento.',
          action: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(220, 48)),
            onPressed: () async {
              if (await showAddVehicleSheet(context) && store.vehicles.isNotEmpty) {
                draft.setVehicle(store.vehicles.last.id);
              }
            },
            child: const Text('Cadastrar veículo'),
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Qual veículo vai ser lavado?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 10),
      for (final v in store.vehicles)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _Choice(
            selected: draft.vehicleId == v.id,
            onTap: () => draft.setVehicle(v.id),
            icon: v.category == 'Moto' ? Icons.two_wheeler : Icons.directions_car,
            title: v.title,
            subtitle: '${v.subtype} · ${v.plate}',
          ),
        ),
      TextButton.icon(onPressed: () => showAddVehicleSheet(context), icon: const Icon(Icons.add), label: const Text('Adicionar outro veículo')),
    ]);
  }
}

class _ServiceStep extends StatelessWidget {
  const _ServiceStep({required this.draft, required this.store, required this.vehicle});
  final BookingDraft draft;
  final AppStore store;
  final Vehicle? vehicle;

  @override
  Widget build(BuildContext context) {
    final list = store.services.where((s) => vehicle == null || s.fits(vehicle!.category)).toList();
    final groups = <String>[];
    for (final s in list) {
      if (!groups.contains(s.group)) groups.add(s.group);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final g in groups) ...[
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(g, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
        for (final s in list.where((x) => x.group == g))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Choice(
              selected: draft.serviceId == s.id,
              onTap: () => draft.setService(s.id),
              icon: Icons.local_car_wash_outlined,
              title: s.name,
              subtitle: s.description,
              trailing: money(s.price),
            ),
          ),
      ],
    ]);
  }
}

class _UnitStep extends StatelessWidget {
  const _UnitStep({required this.draft, required this.store});
  final BookingDraft draft;
  final AppStore store;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final u in store.units)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: UnitCard(u, selected: draft.unitId == u.id, onTap: () => draft.setUnit(u.id)),
          ),
      ]);
}

class _PayStep extends StatelessWidget {
  const _PayStep({required this.draft, required this.store, required this.vehicle, required this.service});
  final BookingDraft draft;
  final AppStore store;
  final Vehicle? vehicle;
  final ServiceItem? service;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            InfoRow('Serviço', service?.name ?? '—'),
            InfoRow('Veículo', vehicle == null ? '—' : '${vehicle!.title} · ${vehicle!.plate}'),
            InfoRow('Unidade', draft.unitId ?? '—'),
            InfoRow('Data e hora', draft.date == null ? '—' : '${dayBr(draft.date!)} às ${draft.time}'),
            const Divider(),
            Row(children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(money(service?.price ?? 0), style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
            ]),
          ]),
        ),
      ),
      const SizedBox(height: 6),
      Text('Horário reservado para você por ${AppConfig.holdMinutes} minutos.', style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 12)),
      const SizedBox(height: 16),
      TextFormField(
        initialValue: draft.note,
        maxLines: 2,
        onChanged: (v) => draft.note = v,
        decoration: const InputDecoration(labelText: 'Algo a dizer? (opcional)', hintText: 'Ex.: banco com mancha, risco na porta'),
      ),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(
        initialValue: draft.preferredStaff.isEmpty ? '' : draft.preferredStaff,
        decoration: const InputDecoration(labelText: 'Colaborador de preferência (opcional)'),
        items: [
          const DropdownMenuItem(value: '', child: Text('Sem preferência')),
          for (final n in AppConfig.staffNames) DropdownMenuItem(value: n, child: Text(n)),
        ],
        onChanged: (v) => draft.preferredStaff = v ?? '',
      ),
      const SizedBox(height: 18),
      Text('Como você quer pagar?', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      _Choice(
        selected: draft.pay == Pay.pix,
        onTap: () => draft.setPay(Pay.pix),
        icon: Icons.pix,
        title: 'Pix',
        subtitle: AppConfig.pixDemo ? 'QR Code ou Copia e Cola (modo demonstração)' : 'QR Code ou Copia e Cola',
      ),
      const SizedBox(height: 8),
      _Choice(
        selected: draft.pay == Pay.local,
        onTap: () => draft.setPay(Pay.local),
        icon: Icons.storefront_outlined,
        title: 'Pagar no local',
        subtitle: 'Em dinheiro ou cartão, na unidade',
      ),
    ]);
  }
}

class _PixView extends StatelessWidget {
  const _PixView({required this.txid, required this.amount});
  final String txid;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final code = pixPayload(amount, txid);
    final t = Theme.of(context);
    return Column(children: [
      if (AppConfig.pixDemo)
        const Padding(padding: EdgeInsets.only(bottom: 12), child: ErrorBanner('Modo demonstração: a chave Pix é fictícia e nenhum valor é cobrado.')),
      Text(money(amount), style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(10),
        child: QrImageView(data: code, size: 220, semanticsLabel: 'QR Code do Pix'),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SelectableText(code, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: code));
          if (context.mounted) showSnack(context, 'Código Pix copiado.');
        },
        icon: const Icon(Icons.copy),
        label: const Text('Copiar código Pix'),
      ),
    ]);
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.selected, required this.onTap, required this.icon, required this.title, this.subtitle = '', this.trailing});
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? t.colorScheme.primary : t.colorScheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(icon, color: t.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (subtitle.isNotEmpty) Text(subtitle, style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 13)),
                ]),
              ),
              if (trailing != null) Text(trailing!, style: const TextStyle(fontWeight: FontWeight.w800)),
              if (selected) Padding(padding: const EdgeInsets.only(left: 8), child: Icon(Icons.check_circle, color: t.colorScheme.primary)),
            ]),
          ),
        ),
      ),
    );
  }
}
