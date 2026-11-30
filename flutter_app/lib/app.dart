import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/auth_service.dart';
import 'data/models.dart';
import 'data/repository.dart';
import 'features/admin/admin_page.dart';
import 'features/auth/login_page.dart';
import 'features/auth/register_page.dart';
import 'features/booking/booking_flow_page.dart';
import 'features/bookings/booking_detail_page.dart';
import 'features/home/home_page.dart';
import 'features/staff/staff_page.dart';
import 'state/app_store.dart';
import 'state/auth_controller.dart';
import 'state/booking_draft.dart';
import 'state/theme_controller.dart';

const _publicRoutes = {'/login', '/register', '/staff-login'};

/// Para onde cada papel vai depois de entrar.
String homeFor(Profile p) => p.isAdmin ? '/admin' : (p.isStaff ? '/staff' : '/home');

/// Decide se a pessoa pode ver [loc]. Devolve outro caminho para redirecionar, ou null para deixar.
String? guard(Profile? p, String loc) {
  if (p == null) return _publicRoutes.contains(loc) ? null : '/login';
  if (_publicRoutes.contains(loc) || loc == '/') return homeFor(p);
  if (loc.startsWith('/admin') && !p.isAdmin) return homeFor(p);
  if (loc.startsWith('/staff') && !p.isStaff) return homeFor(p);
  // telas de cliente não servem para a equipe
  if (p.isStaff && (loc.startsWith('/home') || loc.startsWith('/book'))) return homeFor(p);
  return null;
}

GoRouter buildRouter(AuthController auth) => GoRouter(
      initialLocation: '/',
      refreshListenable: auth,
      redirect: (context, state) => auth.ready ? guard(auth.profile, state.matchedLocation) : null,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const _Splash()),
        GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
        GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
        GoRoute(path: '/staff-login', builder: (_, _) => const StaffLoginPage()),
        GoRoute(path: '/home', builder: (_, _) => const HomePage()),
        GoRoute(path: '/book', builder: (_, _) => const BookingFlowPage()),
        GoRoute(
          path: '/booking/:id',
          builder: (_, s) => BookingDetailPage(bookingId: s.pathParameters['id']!, justCreated: s.uri.queryParameters['new'] == '1'),
          routes: [
            GoRoute(path: 'reschedule', builder: (_, s) => ReschedulePage(bookingId: s.pathParameters['id']!)),
          ],
        ),
        GoRoute(path: '/staff', builder: (_, _) => const StaffPage()),
        GoRoute(path: '/admin', builder: (_, _) => const AdminPage()),
      ],
    );

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Raiz do app. Recebe o acesso ao login e ao banco, então os testes podem trocar por versões em memória.
class CarwashApp extends StatefulWidget {
  const CarwashApp({super.key, required this.authService, required this.repository, this.pollEvery = const Duration(seconds: 15)});
  final AuthService authService;
  final CarwashRepository repository;
  final Duration? pollEvery;

  @override
  State<CarwashApp> createState() => _CarwashAppState();
}

class _CarwashAppState extends State<CarwashApp> {
  late final AuthController _auth = AuthController(widget.authService);
  late final AppStore _store = AppStore(widget.repository, pollEvery: widget.pollEvery);
  final _draft = BookingDraft();
  final _theme = ThemeController();
  late final GoRouter _router = buildRouter(_auth);

  @override
  void initState() {
    super.initState();
    _auth.onSignedIn = _store.start;
    _auth.onSignedOut = () {
      _store.clear();
      _draft.reset();
    };
    _theme.load();
    _auth.init();
  }

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    _store.dispose();
    _draft.dispose();
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: _auth),
          ChangeNotifierProvider.value(value: _store),
          ChangeNotifierProvider.value(value: _draft),
          ChangeNotifierProvider.value(value: _theme),
        ],
        child: Consumer<ThemeController>(
          builder: (_, theme, _) => MaterialApp.router(
            title: 'Carwash',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: theme.mode,
            routerConfig: _router,
          ),
        ),
      );
}
