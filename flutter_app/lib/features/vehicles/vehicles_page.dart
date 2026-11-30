import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/config.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/auth_controller.dart';
import '../../state/app_store.dart';
import '../../widgets/common.dart';
import '../auth/auth_widgets.dart';

/// Aba "Veículos" da garagem do cliente.
class VehiclesTab extends StatelessWidget {
  const VehiclesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.vehicles;
    return Scaffold(
      appBar: AppBar(title: const Text('Meus veículos')),
      floatingActionButton: list.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showAddVehicleSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar veículo'),
            ),
      body: RefreshIndicator(
        onRefresh: () => store.refresh(),
        child: list.isEmpty
            ? ListView(children: [
                SizedBox(
                  height: 420,
                  child: EmptyState(
                    icon: Icons.directions_car_outlined,
                    title: 'Sua garagem está vazia',
                    text: 'Cadastre seu carro ou moto para agendar a lavagem.',
                    action: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                      onPressed: () => showAddVehicleSheet(context),
                      child: const Text('Cadastrar veículo'),
                    ),
                  ),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _VehicleCard(list[i]),
              ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard(this.v);
  final Vehicle v;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        leading: Icon(v.category == 'Moto' ? Icons.two_wheeler : Icons.directions_car, color: t.colorScheme.primary),
        title: Text(v.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${v.category} · ${v.subtype} · ${v.plate}'),
        trailing: IconButton(
          tooltip: 'Remover ${v.model}',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final store = context.read<AppStore>();
            final ok = await confirmAction(
              context,
              title: 'Remover ${v.model}?',
              text: 'O veículo de placa ${v.plate} sai da sua garagem. Veículos com agendamentos não podem ser removidos.',
              action: 'Remover veículo',
            );
            if (!ok) return;
            try {
              await store.repo.deleteVehicle(v.id);
              await store.refresh();
            } on AppFailure catch (e) {
              if (context.mounted) showSnack(context, e.message);
            }
          },
        ),
      ),
    );
  }
}

/// Folha de baixo com o formulário de novo veículo. Devolve true se salvou.
Future<bool> showAddVehicleSheet(BuildContext context) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<AppStore>(),
      child: Provider.value(value: context.read<AuthController>(), child: const _AddVehicleForm()),
    ),
  );
  return r ?? false;
}

class _AddVehicleForm extends StatefulWidget {
  const _AddVehicleForm();

  @override
  State<_AddVehicleForm> createState() => _AddVehicleFormState();
}

class _AddVehicleFormState extends State<_AddVehicleForm> {
  final _form = GlobalKey<FormState>();
  final _model = TextEditingController();
  final _plate = TextEditingController();
  String _cat = 'Carro';
  String _sub = 'Sedan';
  String? _color;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _model.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = context.read<AppStore>();
    final me = context.read<AuthController>().profile!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await store.repo.addVehicle(Vehicle(
        id: const Uuid().v4(),
        userId: me.id,
        category: _cat,
        subtype: _sub,
        model: _model.text.trim(),
        color: _color!,
        plate: _plate.text,
      ));
      await store.refresh();
      if (mounted) Navigator.pop(context, true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subs = AppConfig.vehicleCategories[_cat]!;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Novo veículo', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              segments: [for (final c in AppConfig.vehicleCategories.keys) ButtonSegment(value: c, label: Text(c))],
              selected: {_cat},
              onSelectionChanged: (s) => setState(() {
                _cat = s.first;
                _sub = AppConfig.vehicleCategories[_cat]!.first;
              }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: ValueKey(_cat),
              initialValue: _sub,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: [for (final s in subs) DropdownMenuItem(value: s, child: Text(s))],
              onChanged: (v) => setState(() => _sub = v ?? _sub),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _model,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Modelo', hintText: 'Ex.: Gol, Onix, CG 160'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Informe o modelo.' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _color,
              decoration: const InputDecoration(labelText: 'Cor'),
              items: [for (final c in AppConfig.colors) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _color = v),
              validator: (v) => v == null ? 'Informe a cor.' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _plate,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [MaskFormatter(maskPlate)],
              decoration: const InputDecoration(labelText: 'Placa Mercosul', hintText: 'ABC1D23'),
              validator: (v) => validPlate(v ?? '') ? null : 'Placa Mercosul inválida. Ex.: ABC1D23.',
            ),
            if (_error != null) ...[const SizedBox(height: 14), ErrorBanner(_error!)],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Text('Salvar veículo'),
            ),
          ]),
        ),
      ),
    );
  }
}
