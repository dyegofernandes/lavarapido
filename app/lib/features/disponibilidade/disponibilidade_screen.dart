import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_store.dart';

class DisponibilidadeScreen extends StatefulWidget {
  const DisponibilidadeScreen({super.key});

  @override
  State<DisponibilidadeScreen> createState() => _DisponibilidadeScreenState();
}

class _DisponibilidadeScreenState extends State<DisponibilidadeScreen> {
  late DateTime _mes;
  final Set<DateTime> _diasSelecionados = {};
  final List<Duration> _horasRascunho = [];
  bool _salvando = false;

  static const _diasSemana = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _mes = DateTime(now.year, now.month);
  }

  DateTime _only(DateTime d) => DateTime(d.year, d.month, d.day);

  String _fmtHora(Duration h) {
    final hh = h.inHours.toString().padLeft(2, '0');
    final mm = (h.inMinutes % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _addHora() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      helpText: 'Horário a liberar',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    final h = Duration(hours: picked.hour, minutes: picked.minute);
    if (_horasRascunho.any((x) => x.inMinutes == h.inMinutes)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este horário já está na lista.')),
      );
      return;
    }
    setState(() {
      _horasRascunho.add(h);
      _horasRascunho.sort((a, b) => a.compareTo(b));
    });
  }

  Future<void> _salvar() async {
    final store = context.read<AppStore>();
    setState(() => _salvando = true);
    final err = await store.salvarDisponibilidades(
      dias: _diasSelecionados.toList(),
      horas: List.of(_horasRascunho),
    );
    if (!mounted) return;
    setState(() => _salvando = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    setState(() {
      _diasSelecionados.clear();
      _horasRascunho.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dias liberados! Clientes já podem agendar nestas datas.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final liberadas = store.datasLiberadas();
    final mesLabel = DateFormat('MMMM yyyy', 'pt_BR').format(_mes);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          'Liberar agenda',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(
          '1) Toque nos dias do calendário\n'
          '2) Adicione os horários\n'
          '3) Toque em Salvar — só então os clientes podem marcar.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: 16),
        _calendario(store, mesLabel),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Horários (${_horasRascunho.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            FilledButton.icon(
              onPressed: _addHora,
              icon: const Icon(Icons.add),
              label: const Text('Horário'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_horasRascunho.isEmpty)
          Text(
            'Nenhum horário ainda. Ex.: 08:00, 09:00, 14:00…',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final h in _horasRascunho)
                InputChip(
                  label: Text(_fmtHora(h)),
                  onDeleted: () => setState(() => _horasRascunho.remove(h)),
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _salvando ? null : _salvar,
          icon: _salvando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.lock_open),
          label: Text(
            _salvando
                ? 'Salvando…'
                : 'Salvar e liberar '
                    '(${_diasSelecionados.length} dia(s) × ${_horasRascunho.length} horário(s))',
          ),
        ),
        if (_diasSelecionados.isNotEmpty) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(_diasSelecionados.clear),
            child: const Text('Limpar seleção do calendário'),
          ),
        ],
        const SizedBox(height: 28),
        Text(
          'Já liberados',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (liberadas.isEmpty)
          Text(
            'Nenhuma data liberada. Clientes não conseguem agendar até você salvar.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
          )
        else
          ...liberadas.map((dia) {
            final horas = store.disponibilidadesDoDia(dia);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                child: ExpansionTile(
                  shape: const Border(),
                  title: Text(
                    DateFormat("EEE, d 'de' MMM", 'pt_BR').format(dia),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    '${horas.length} horário(s)',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  trailing: IconButton(
                    tooltip: 'Fechar este dia',
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () async {
                      await store.limparDiaLiberado(dia);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Dia fechado para agendamento.'),
                          ),
                        );
                      }
                    },
                  ),
                  children: [
                    for (final item in horas)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.schedule, color: AppColors.primary),
                        title: Text(item.horaLabel),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => store.removerDisponibilidade(item.id),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _calendario(AppStore store, String mesLabel) {
    final primeiro = DateTime(_mes.year, _mes.month, 1);
    final diasNoMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    // DateTime.weekday: 1=Mon … 7=Sun → grid starts Sunday
    final offset = primeiro.weekday % 7;
    final hoje = _only(DateTime.now());
    final totalCells = ((offset + diasNoMes + 6) ~/ 7) * 7;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _mes = DateTime(_mes.year, _mes.month - 1);
                }),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  mesLabel,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _mes = DateTime(_mes.year, _mes.month + 1);
                }),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (final d in _diasSemana)
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (context, index) {
              final dayNum = index - offset + 1;
              if (dayNum < 1 || dayNum > diasNoMes) {
                return const SizedBox.shrink();
              }
              final date = DateTime(_mes.year, _mes.month, dayNum);
              final only = _only(date);
              final passado = only.isBefore(hoje);
              final selecionado = _diasSelecionados.contains(only);
              final jaLiberado = store.diaEstaAberto(only);

              Color bg = Colors.transparent;
              Color fg = AppColors.ink;
              if (passado) {
                fg = AppColors.muted.withValues(alpha: 0.45);
              } else if (selecionado) {
                bg = AppColors.primary;
                fg = Colors.white;
              } else if (jaLiberado) {
                bg = AppColors.primary.withValues(alpha: 0.22);
                fg = AppColors.ink;
              }

              return Material(
                color: bg,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: passado
                      ? null
                      : () => setState(() {
                            if (selecionado) {
                              _diasSelecionados.remove(only);
                            } else {
                              _diasSelecionados.add(only);
                            }
                          }),
                  child: Center(
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legenda(AppColors.primary, 'Selecionado'),
              const SizedBox(width: 12),
              _legenda(
                AppColors.primary.withValues(alpha: 0.22),
                'Já liberado',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legenda(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 11)),
      ],
    );
  }
}
