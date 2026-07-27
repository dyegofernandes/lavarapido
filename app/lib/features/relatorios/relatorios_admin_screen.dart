import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';

class RelatoriosAdminScreen extends StatelessWidget {
  const RelatoriosAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final meses = store.relatorioMensalArrecadacao();
    final aReceber = store.agendamentosAReceber;

    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Text(
                    'Relatórios',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Controle do que entrou na conta e do que ainda falta receber',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _resumoCard(
                      context,
                      titulo: 'Na conta',
                      valor: formatBrl(store.totalRecebidoConta),
                      cor: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _resumoCard(
                      context,
                      titulo: 'A receber',
                      valor: formatBrl(store.totalAReceber),
                      cor: AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _resumoCard(
                context,
                titulo: 'Total consolidado',
                valor: formatBrl(store.arrecadacaoTotal),
                cor: AppColors.primary,
                subtitle: '${store.lavagensConcluidasTotal} lavagens',
              ),
              const SizedBox(height: 24),
              Text('A receber', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (aReceber.isEmpty)
                const Text('Nenhum valor pendente.')
              else
                ...aReceber.map((a) {
                  final c = store.clienteById(a.clienteId);
                  final s = store.servicoById(a.servicoId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        onTap: () => context.push('/agendamento/${a.id}'),
                        title: Text(c?.nome ?? 'Cliente'),
                        subtitle: Text(
                          '${s?.nome ?? 'Serviço'}\n'
                          '${a.pagarEm != null ? 'Pagar até ${formatDate(a.pagarEm!)}' : 'Sem data'}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          formatBrl(s?.preco ?? 0),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 20),
              Text('Por mês', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (meses.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('Ainda não há lavagens concluídas.'),
                )
              else
                ...meses.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        title: Text(m.label),
                        subtitle: Text(
                          '${m.quantidade} lavagens\n'
                          'Pago ${formatBrl(m.totalPago)} · A receber ${formatBrl(m.totalAReceber)}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          formatBrl(m.total),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumoCard(
    BuildContext context, {
    required String titulo,
    required String valor,
    required Color cor,
    String? subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Text(
            valor,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: cor,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
