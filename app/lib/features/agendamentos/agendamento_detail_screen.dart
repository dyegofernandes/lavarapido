import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/whatsapp.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class AgendamentoDetailScreen extends StatelessWidget {
  const AgendamentoDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final ag = store.agendamentoById(id);
    if (ag == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Agendamento')),
        body: const Center(child: Text('Não encontrado')),
      );
    }

    final cliente = store.clienteById(ag.clienteId);
    final servico = store.servicoById(ag.servicoId);
    final fotos = store.fotosDo(ag.id);
    final admin = store.isAdmin;

    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Text(
                      admin ? 'Detalhe do agendamento' : 'Status da lavagem',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StatusChip(status: ag.status, large: true),
              if (ag.status == AgendamentoStatus.entregue) ...[
                const SizedBox(height: 10),
                _pagamentoInfo(context, ag, servico),
              ],
              const SizedBox(height: 16),
              _block(
                context,
                title: 'Cliente e veículo',
                child: Text(
                  '${cliente?.nome ?? '-'}\n'
                  '${cliente?.placa ?? '-'} · ${cliente?.modelo ?? '-'}\n'
                  'Tel: ${cliente?.telefone ?? '-'}',
                ),
              ),
              _block(
                context,
                title: 'Serviço',
                child: Text(
                  '${servico?.nome ?? '-'}\n'
                  '${formatDateTime(ag.inicio)} — ${formatTime(ag.fim)}\n'
                  '${servico != null ? formatBrl(servico.preco) : ''}',
                ),
              ),
              if (admin) ...[
                Text('Status', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AgendamentoStatus.values.map((s) {
                    return ChoiceChip(
                      label: Text(s.label),
                      selected: ag.status == s,
                      onSelected: (_) async {
                        if (s == AgendamentoStatus.entregue) {
                          await _fluxoEntregaPagamento(context, store, ag);
                        } else {
                          await store.atualizarStatus(ag.id, s);
                        }
                      },
                    );
                  }).toList(),
                ),
                if (ag.status == AgendamentoStatus.entregue && !ag.estaPago) ...[
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await store.registrarPagamento(
                        agendamentoId: ag.id,
                        pagamentoStatus: 'pago',
                        pagoEm: DateTime.now(),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Marcado como pago.')),
                        );
                      }
                    },
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Confirmar que foi pago agora'),
                  ),
                ],
                const SizedBox(height: 16),
                Text('WhatsApp', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => openWhatsApp(
                        phone: cliente?.telefone ?? '',
                        message:
                            'Olá ${cliente?.nome ?? ''}! Começamos a lavagem do seu ${cliente?.modelo ?? 'veículo'} (${cliente?.placa ?? ''}).',
                      ),
                      child: const Text('Avisar que iniciou'),
                    ),
                    OutlinedButton(
                      onPressed: () => openWhatsApp(
                        phone: cliente?.telefone ?? '',
                        message:
                            'Olá ${cliente?.nome ?? ''}! Seu carro já está pronto para retirada no ${store.empresa.nome}.',
                      ),
                      child: const Text('Avisar que está pronto'),
                    ),
                    OutlinedButton(
                      onPressed: () => openWhatsApp(
                        phone: cliente?.telefone ?? '',
                        message:
                            'Olá ${cliente?.nome ?? ''}! Mensagem do ${store.empresa.nome}: ',
                      ),
                      child: const Text('Mensagem livre'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final day = await showDatePicker(
                            context: context,
                            initialDate: store.diaEstaAberto(ag.inicio)
                                ? ag.inicio
                                : (store.proximoDiaAberto() ?? DateTime.now()),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 60)),
                            selectableDayPredicate: store.diaEstaAberto,
                          );
                          if (day == null || !context.mounted) return;
                          final slots = store.slotsLivres(
                            day,
                            duracaoMinutos: servico?.duracaoMinutos,
                          );
                          if (slots.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Sem horários livres neste dia.'),
                              ),
                            );
                            return;
                          }
                          final chosen = await showModalBottomSheet<DateTime>(
                            context: context,
                            builder: (context) => ListView(
                              children: slots
                                  .map(
                                    (s) => ListTile(
                                      title: Text(formatTime(s)),
                                      onTap: () => Navigator.pop(context, s),
                                    ),
                                  )
                                  .toList(),
                            ),
                          );
                          if (chosen == null) return;
                          final err = await store.remarcar(ag.id, chosen);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err ?? 'Remarcado.')),
                            );
                          }
                        },
                        child: const Text('Remarcar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () => store.cancelarAgendamento(ag.id),
                        child: const Text('Cancelar'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                    );
                    if (picked == null) return;
                    final bytes = await picked.readAsBytes();
                    await store.adicionarFoto(
                      agendamentoId: ag.id,
                      tipo: FotoTipo.antes,
                      bytes: bytes,
                      filename: picked.name,
                    );
                  },
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Adicionar foto'),
                ),
              ],
              const SizedBox(height: 16),
              Text('Fotos', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (fotos.isEmpty)
                const Text('Nenhuma foto ainda.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: fotos.map((f) {
                    final remote = f.url.startsWith('http');
                    return Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: remote
                          ? Image.network(f.url, fit: BoxFit.cover)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.photo, color: AppColors.primary),
                                Text(f.tipo.name, style: const TextStyle(fontSize: 11)),
                              ],
                            ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pagamentoInfo(
    BuildContext context,
    Agendamento ag,
    Servico? servico,
  ) {
    final valor = servico != null ? formatBrl(servico.preco) : '';
    late String texto;
    late Color cor;
    if (ag.estaPago) {
      texto =
          'Pago${ag.pagoEm != null ? ' em ${formatDate(ag.pagoEm!)}' : ''} · $valor';
      cor = AppColors.success;
    } else if (ag.aPrazo) {
      texto =
          'A receber${ag.pagarEm != null ? ' até ${formatDate(ag.pagarEm!)}' : ''} · $valor';
      cor = AppColors.warning;
    } else {
      texto = 'Pagamento pendente · $valor';
      cor = AppColors.danger;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cor.withValues(alpha: 0.35)),
      ),
      child: Text(
        texto,
        style: TextStyle(color: cor, fontWeight: FontWeight.w700),
      ),
    );
  }

  Future<void> _fluxoEntregaPagamento(
    BuildContext context,
    AppStore store,
    Agendamento ag,
  ) async {
    final escolha = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.bgBottom,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pagamento da lavagem',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text('O cliente já pagou ou ficou para pagar depois?'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, 'pago'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Foi pago'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, 'a_prazo'),
                  icon: const Icon(Icons.event_outlined),
                  label: const Text('Ficou para pagar (escolher dia)'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (escolha == null || !context.mounted) return;

    if (escolha == 'pago') {
      await store.atualizarStatus(
        ag.id,
        AgendamentoStatus.entregue,
        pagamentoStatus: 'pago',
        pagoEm: DateTime.now(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entregue e marcado como pago.')),
        );
      }
      return;
    }

    final dia = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Dia combinado para pagar',
    );
    if (dia == null || !context.mounted) return;

    await store.atualizarStatus(
      ag.id,
      AgendamentoStatus.entregue,
      pagamentoStatus: 'a_prazo',
      pagarEm: dia,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Entregue. A receber até ${formatDate(dia)}.')),
      );
    }
  }

  Widget _block(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
