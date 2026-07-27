import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class NotificacoesScreen extends StatelessWidget {
  const NotificacoesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.notificacoes;

    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Text(
                      'Notificações',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('Nenhuma notificação ainda.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final n = list[i];
                          return Material(
                            color: n.lida
                                ? AppColors.surface
                                : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            child: ListTile(
                              onTap: () => store.marcarNotificacaoLida(n.id),
                              leading: Icon(
                                switch (n.tipo) {
                                  NotificacaoTipo.status => Icons.local_car_wash,
                                  NotificacaoTipo.promocao => Icons.local_offer,
                                  NotificacaoTipo.lembrete => Icons.alarm,
                                  NotificacaoTipo.geral => Icons.notifications,
                                },
                                color: AppColors.primary,
                              ),
                              title: Text(
                                n.titulo,
                                style: TextStyle(
                                  fontWeight:
                                      n.lida ? FontWeight.w500 : FontWeight.w700,
                                ),
                              ),
                              subtitle: Text('${n.corpo}\n${formatDateTime(n.createdAt)}'),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
