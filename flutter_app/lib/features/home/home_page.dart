import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../state/app_store.dart';
import '../../state/auth_controller.dart';
import '../../state/booking_draft.dart';
import '../../state/theme_controller.dart';
import '../../widgets/common.dart';
import '../bookings/bookings_page.dart';
import '../units/units_page.dart';
import '../vehicles/vehicles_page.dart';

/// Casca do cliente: 4 abas (Início, Agendamentos, Veículos, Unidades).
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    const tabs = [_StartTab(), BookingsTab(), VehiclesTab(), UnitsTab()];
    return Scaffold(
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Agendamentos'),
          NavigationDestination(icon: Icon(Icons.directions_car_outlined), selectedIcon: Icon(Icons.directions_car), label: 'Veículos'),
          NavigationDestination(icon: Icon(Icons.place_outlined), selectedIcon: Icon(Icons.place), label: 'Unidades'),
        ],
      ),
    );
  }
}

class _StartTab extends StatelessWidget {
  const _StartTab();

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthController>().profile!;
    final store = context.watch<AppStore>();
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final next = store.bookings.where((b) => b.status != Status.done && !b.canceled).toList()
      ..sort((a, b) => '${a.date} ${a.time}'.compareTo('${b.date} ${b.time}'));
    return Scaffold(
      appBar: AppBar(
        title: Image.asset(dark ? 'assets/logo-carro-escuro.webp' : 'assets/logo-carro-claro.webp', height: 36, semanticLabel: 'Carwash'),
        actions: [
          AppMenu(
            onTheme: context.read<ThemeController>().set,
            onLogout: () => context.read<AuthController>().signOut(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => store.refresh(),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Olá, ${me.displayName.split(' ').first}!', style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Qualidade e brilho impecável para o seu veículo.', style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
          if (store.error != null) ...[const SizedBox(height: 12), ErrorBanner(store.error!)],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              context.read<BookingDraft>().reset();
              context.push('/book');
            },
            icon: const Icon(Icons.local_car_wash),
            label: const Text('Agendar lavagem'),
          ),
          const SizedBox(height: 24),
          Text('Próxima lavagem', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (store.loading && store.bookings.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (next.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Nenhuma lavagem marcada. Toque em “Agendar lavagem” para escolher o serviço e o horário.',
                    style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
              ),
            )
          else
            BookingCard(next.first),
          const SizedBox(height: 24),
          Text('Serviços', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: Column(children: [
              for (final s in store.services)
                ListTile(
                  dense: true,
                  title: Text(s.name),
                  subtitle: s.onlyCategory == null ? null : Text('Só para ${s.onlyCategory!.toLowerCase()}'),
                  trailing: Text(money(s.price), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
