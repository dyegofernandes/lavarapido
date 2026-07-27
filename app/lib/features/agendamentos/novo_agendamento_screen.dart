import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class NovoAgendamentoScreen extends StatefulWidget {
  const NovoAgendamentoScreen({super.key, this.forCliente = false});

  final bool forCliente;

  @override
  State<NovoAgendamentoScreen> createState() => _NovoAgendamentoScreenState();
}

class _NovoAgendamentoScreenState extends State<NovoAgendamentoScreen> {
  int _step = 0;
  String? _clienteId;
  String? _servicoId;
  DateTime _day = DateTime.now();
  DateTime? _slot;
  bool _saving = false;
  bool _didInitCliente = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitCliente || !widget.forCliente) return;
    _didInitCliente = true;
    final store = context.read<AppStore>();
    _clienteId = store.clienteDoUsuario()?.id;
    final aberto = store.proximoDiaAberto();
    if (aberto != null) _day = aberto;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final servicos = store.servicos.where((s) => s.ativo).toList();
    final servico = _servicoId == null ? null : store.servicoById(_servicoId!);
    final slots = servico == null
        ? <DateTime>[]
        : store.slotsLivres(_day, duracaoMinutos: servico.duracaoMinutos);
    final diaAberto = store.diaEstaAberto(_day);

    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Text(
                      widget.forCliente ? 'Agendar lavagem' : 'Novo agendamento',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
                Text('Passo ${_step + 1} de 4'),
                const SizedBox(height: 12),
                Expanded(
                  child: _buildStep(store, servicos, slots, servico, diaAberto),
                ),
                FilledButton(
                  onPressed: _saving ? null : () => _next(store),
                  child: Text(
                    _step == 3
                        ? (_saving ? 'Salvando...' : 'Confirmar')
                        : 'Continuar',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(
    AppStore store,
    List<Servico> servicos,
    List<DateTime> slots,
    Servico? servico,
    bool diaAberto,
  ) {
    switch (_step) {
      case 0:
        if (widget.forCliente) {
          final c = store.clienteDoUsuario();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cliente', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                c == null
                    ? 'Complete seu cadastro de veículo no perfil admin ou crie conta com placa.'
                    : '${c.nome}\n${c.placa} · ${c.modelo}',
              ),
              const SizedBox(height: 16),
              Text('Escolha o serviço', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Expanded(child: _servicoList(servicos)),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Escolha o cliente', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: store.clientes
                    .map(
                      (c) => RadioListTile<String>(
                        value: c.id,
                        groupValue: _clienteId,
                        onChanged: (v) => setState(() => _clienteId = v),
                        title: Text(c.nome),
                        subtitle: Text('${c.placa} · ${c.telefone}'),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Escolha o serviço', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Expanded(child: _servicoList(servicos)),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data e horário', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Só dias que o lava-rápido liberou no calendário.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final primeiro = store.proximoDiaAberto();
                if (primeiro == null) {
                  _toast('Nenhum dia liberado ainda. Peça ao lava-rápido para abrir a agenda.');
                  return;
                }
                final initial =
                    store.diaEstaAberto(_day) ? _day : primeiro;
                final last = store.ultimaDataLiberada();
                final d = await showDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: DateTime(
                    DateTime.now().year,
                    DateTime.now().month,
                    DateTime.now().day,
                  ),
                  lastDate: last.isBefore(primeiro) ? primeiro : last,
                  selectableDayPredicate: (day) => store.diaEstaAberto(day),
                  helpText: 'Só dias liberados pelo lava-rápido',
                );
                if (d != null) {
                  setState(() {
                    _day = d;
                    _slot = null;
                  });
                }
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(formatDate(_day)),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: !diaAberto
                  ? const Center(
                      child: Text(
                        'Este dia não está liberado na agenda.\nEscolha outro dia.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : slots.isEmpty
                      ? const Center(
                          child: Text(
                            'Sem horários livres neste dia.\n(Todos ocupados ou já passaram)',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView(
                          children: slots
                              .map(
                                (s) => RadioListTile<DateTime>(
                                  value: s,
                                  groupValue: _slot,
                                  onChanged: (v) => setState(() => _slot = v),
                                  title: Text(formatTime(s)),
                                ),
                              )
                              .toList(),
                        ),
            ),
          ],
        );
      default:
        final cliente =
            _clienteId == null ? null : store.clienteById(_clienteId!);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirmar', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text('Cliente: ${cliente?.nome ?? '-'}'),
            Text('Veículo: ${cliente?.placa ?? '-'} · ${cliente?.modelo ?? '-'}'),
            Text('Serviço: ${servico?.nome ?? '-'}'),
            Text('Valor: ${servico != null ? formatBrl(servico.preco) : '-'}'),
            Text(
              'Horário: ${_slot == null ? '-' : formatDateTime(_slot!)}',
            ),
          ],
        );
    }
  }

  Widget _servicoList(List<Servico> servicos) {
    return ListView(
      children: servicos
          .map(
            (s) => RadioListTile<String>(
              value: s.id,
              groupValue: _servicoId,
              onChanged: (v) => setState(() => _servicoId = v),
              title: Text(s.nome),
              subtitle: Text('${s.duracaoMinutos} min · ${formatBrl(s.preco)}'),
            ),
          )
          .toList(),
    );
  }

  Future<void> _next(AppStore store) async {
    if (_step == 0) {
      if (widget.forCliente) {
        if (_clienteId == null) {
          _toast('Cliente não encontrado.');
          return;
        }
        if (_servicoId == null) {
          _toast('Escolha um serviço');
          return;
        }
        final aberto = store.proximoDiaAberto();
        if (aberto == null) {
          _toast('Nenhum dia liberado na agenda ainda.');
          return;
        }
        setState(() {
          _step = 2;
          _day = aberto;
          _slot = null;
        });
        return;
      }
      if (_clienteId == null) {
        _toast('Escolha um cliente');
        return;
      }
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      if (_servicoId == null) {
        _toast('Escolha um serviço');
        return;
      }
      final aberto = store.proximoDiaAberto();
      if (aberto == null) {
        _toast('Nenhum dia liberado na agenda ainda.');
        return;
      }
      setState(() {
        _step = 2;
        _day = aberto;
        _slot = null;
      });
      return;
    }
    if (_step == 2) {
      if (!store.diaEstaAberto(_day)) {
        _toast('Este dia não está liberado na agenda.');
        return;
      }
      if (_slot == null) {
        _toast('Escolha um horário liberado');
        return;
      }
      if (!store.horarioEstaDisponivel(_slot!)) {
        _toast('Horário inválido. Escolha um da lista.');
        return;
      }
      setState(() => _step = 3);
      return;
    }

    setState(() => _saving = true);
    final err = await store.criarAgendamento(
      clienteId: _clienteId!,
      servicoId: _servicoId!,
      inicio: _slot!,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      _toast(err);
      return;
    }
    _toast('Agendamento criado!');
    context.pop();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
