import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/brand_header.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class ClienteHomeScreen extends StatelessWidget {
  const ClienteHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final cliente = store.clienteDoUsuario();
    final proximo = cliente == null ? null : store.proximoDoCliente(cliente.id);
    final historico = cliente == null ? <Agendamento>[] : store.agendamentosDoCliente(cliente.id);
    final servico = proximo == null ? null : store.servicoById(proximo.servicoId);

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
                    Expanded(child: BrandHeader(empresa: store.empresa, compact: true)),
                    IconButton(
                      tooltip: 'Notificações',
                      onPressed: () => context.push('/cliente/notificacoes'),
                      icon: Badge(
                        isLabelVisible: store.notificacoesNaoLidas > 0,
                        label: Text('${store.notificacoesNaoLidas}'),
                        child: const Icon(Icons.notifications_outlined),
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        await store.logout();
                        if (context.mounted) context.go('/login');
                      },
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Olá, ${store.currentUser?.nome.split(' ').first ?? 'cliente'}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      store.empresa.mensagemBoasVindas ?? 'Acompanhe sua lavagem aqui.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.muted),
                    ),
                    if (cliente != null) ...[
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) {
                          final extrato = store.extratoCliente(cliente.id);
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Seu extrato',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${extrato.visitas} atendimentos · ${formatBrl(extrato.gasto)} gastos',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        color: AppColors.primary,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Lavagens prontas ou entregues neste lava-rápido.',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.muted,
                                      ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('Seu carro', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.12),
                            AppColors.accent.withValues(alpha: 0.10),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: proximo == null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Nenhuma lavagem em andamento',
                                  style: Theme.of(context).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                const Text('Agende um horário e acompanhe o status por aqui.'),
                              ],
                            )
                          : InkWell(
                              onTap: () => context.push('/agendamento/${proximo.id}'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  StatusChip(status: proximo.status, large: true),
                                  const SizedBox(height: 12),
                                  Text(
                                    servico?.nome ?? 'Serviço',
                                    style: Theme.of(context).textTheme.headlineSmall,
                                  ),
                                  Text(
                                    '${formatDateTime(proximo.inicio)} · ${cliente?.placa ?? ''}',
                                    style: Theme.of(context).textTheme.bodyLarge,
                                  ),
                                  if (proximo.status == AgendamentoStatus.pronto)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        'Seu carro está pronto para retirada!',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              color: AppColors.success,
                                            ),
                                      ),
                                    ),
                                  if (proximo.status == AgendamentoStatus.emAndamento)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        'Lavagem iniciada — já estamos cuidando do seu veículo.',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              color: AppColors.warning,
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => context.push('/cliente/agendar'),
                      icon: const Icon(Icons.event_available),
                      label: const Text('Agendar lavagem'),
                    ),
                    const SizedBox(height: 28),
                    Text('Histórico', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    ...historico.take(8).map((a) {
                      final s = store.servicoById(a.servicoId);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(s?.nome ?? 'Serviço'),
                        subtitle: Text(formatDateTime(a.inicio)),
                        trailing: StatusChip(status: a.status),
                        onTap: () => context.push('/agendamento/${a.id}'),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
