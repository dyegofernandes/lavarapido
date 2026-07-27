import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/app_store.dart';

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  DateTime _day = DateTime.now();

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _day = picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final items = store.agendamentosDoDia(_day);
    final label = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(_day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Agenda do dia', style: Theme.of(context).textTheme.headlineSmall),
                    TextButton.icon(
                      onPressed: _pickDay,
                      icon: const Icon(Icons.event, size: 18),
                      label: Text(label),
                    ),
                  ],
                ),
              ),
              FilledButton.tonal(
                onPressed: () => _bloquear(store),
                child: const Text('Bloquear'),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('Nenhum agendamento neste dia.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final ag = items[i];
                    final cliente = store.clienteById(ag.clienteId);
                    final servico = store.servicoById(ag.servicoId);
                    return Material(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => context.push('/agendamento/${ag.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 58,
                                child: Text(
                                  formatTime(ag.inicio),
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        color: AppColors.primary,
                                      ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cliente?.nome ?? 'Cliente',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    Text(
                                      '${servico?.nome ?? '-'} · ${cliente?.placa ?? ''}',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: AppColors.muted,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(status: ag.status),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: FilledButton.icon(
            onPressed: () => context.push('/novo-agendamento'),
            icon: const Icon(Icons.add),
            label: const Text('Novo agendamento'),
          ),
        ),
      ],
    );
  }

  Future<void> _bloquear(AppStore store) async {
    final inicio = DateTime(_day.year, _day.month, _day.day, 12);
    final fim = inicio.add(Duration(minutes: store.empresa.slotMinutos));
    final err = await store.adicionarBloqueio(inicio, fim, 'Intervalo bloqueado');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Horário das ${formatTime(inicio)} bloqueado.')),
    );
  }
}
