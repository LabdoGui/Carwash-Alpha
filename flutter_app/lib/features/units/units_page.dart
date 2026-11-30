import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../widgets/common.dart';

/// Aba "Unidades": endereço e "Como chegar" (abre o app de mapas do aparelho).
class UnitsTab extends StatelessWidget {
  const UnitsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Nossas unidades')),
      body: RefreshIndicator(
        onRefresh: () => store.refresh(),
        child: store.units.isEmpty
            ? ListView(children: const [SizedBox(height: 420, child: EmptyState(icon: Icons.place_outlined, title: 'Carregando as unidades…'))])
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: store.units.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => UnitCard(store.units[i]),
              ),
      ),
    );
  }
}

Uri mapsUri(UnitInfo u) => Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': u.lat != null && u.lng != null ? '${u.lat},${u.lng}' : '${u.id} ${u.address} São Paulo',
    });

class UnitCard extends StatelessWidget {
  const UnitCard(this.u, {super.key, this.onTap, this.selected = false});
  final UnitInfo u;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? t.colorScheme.primary : t.colorScheme.outlineVariant, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.place, color: t.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u.id, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 2),
                Text(u.address.isEmpty ? 'Endereço a confirmar' : u.address, style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
                if (u.approx)
                  Text('Localização aproximada', style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 12)),
              ]),
            ),
            IconButton(
              tooltip: 'Como chegar em ${u.id}',
              icon: const Icon(Icons.directions),
              onPressed: () => launchUrl(mapsUri(u), mode: LaunchMode.externalApplication),
            ),
          ]),
        ),
      ),
    );
  }
}
