import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/brand_header.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';
import '../clientes/clientes_screen.dart';
import '../configuracoes/configuracoes_screen.dart';
import '../disponibilidade/disponibilidade_screen.dart';
import '../relatorios/graficos_screen.dart';
import '../servicos/servicos_screen.dart';
import 'agenda_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    // Com 6 itens, NavigationBar fica apertado: Agenda, Horários, Clientes,
    // Serviços, Gráficos, Config — ok em telas modernas.
    final pages = [
      const AgendaScreen(),
      const DisponibilidadeScreen(),
      const ClientesScreen(),
      const ServicosScreen(),
      const GraficosScreen(),
      const ConfiguracoesScreen(),
    ];

    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          child: Column(
            children: [
              DemoBanner(store: store),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: BrandHeader(empresa: store.empresa, compact: true),
                    ),
                    IconButton(
                      tooltip: 'Sair',
                      onPressed: () async {
                        await store.logout();
                        if (context.mounted) context.go('/login');
                      },
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
              ),
              Expanded(child: pages[_index]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Horários',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Clientes',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_car_wash_outlined),
            selectedIcon: Icon(Icons.local_car_wash),
            label: 'Serviços',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Gráficos',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Config',
          ),
        ],
      ),
    );
  }
}
