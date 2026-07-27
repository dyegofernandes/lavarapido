import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/app_store.dart';
import 'features/agenda/admin_shell.dart';
import 'features/agendamentos/agendamento_detail_screen.dart';
import 'features/agendamentos/novo_agendamento_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/cliente_home/cliente_home_screen.dart';
import 'features/comunicados/comunicados_screen.dart';
import 'features/notificacoes/notificacoes_screen.dart';
import 'features/relatorios/relatorios_admin_screen.dart';

class LavaRapidoApp extends StatefulWidget {
  const LavaRapidoApp({super.key});

  @override
  State<LavaRapidoApp> createState() => _LavaRapidoAppState();
}

class _LavaRapidoAppState extends State<LavaRapidoApp> {
  late final AppStore _store;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _store = AppStore()..init();
    _router = GoRouter(
      initialLocation: '/',
      refreshListenable: _store,
      redirect: (context, state) {
        final logged = _store.isLoggedIn;
        final loc = state.matchedLocation;
        final authRoutes = {'/', '/login', '/registro'};
        if (!_store.ready) return null;
        if (!logged && !authRoutes.contains(loc)) return '/login';
        if (logged && (loc == '/login' || loc == '/registro')) {
          return _store.isAdmin ? '/admin' : '/cliente';
        }
        if (logged && loc.startsWith('/admin') && !_store.isAdmin) {
          return '/cliente';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(path: '/registro', builder: (_, __) => const RegisterScreen()),
        GoRoute(path: '/admin', builder: (_, __) => const AdminShell()),
        GoRoute(path: '/cliente', builder: (_, __) => const ClienteHomeScreen()),
        GoRoute(
          path: '/agendamento/:id',
          builder: (_, state) => AgendamentoDetailScreen(
            id: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: '/novo-agendamento',
          builder: (_, __) => const NovoAgendamentoScreen(),
        ),
        GoRoute(
          path: '/cliente/agendar',
          builder: (_, __) => const NovoAgendamentoScreen(forCliente: true),
        ),
        GoRoute(
          path: '/cliente/notificacoes',
          builder: (_, __) => const NotificacoesScreen(),
        ),
        GoRoute(
          path: '/admin/comunicados',
          builder: (_, __) => const ComunicadosScreen(),
        ),
        GoRoute(
          path: '/admin/relatorios',
          builder: (_, __) => const RelatoriosAdminScreen(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _store,
      child: MaterialApp.router(
        title: 'Pepedo Estética',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        routerConfig: _router,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
