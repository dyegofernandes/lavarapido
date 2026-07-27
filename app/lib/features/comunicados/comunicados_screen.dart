import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class ComunicadosScreen extends StatefulWidget {
  const ComunicadosScreen({super.key});

  @override
  State<ComunicadosScreen> createState() => _ComunicadosScreenState();
}

class _ComunicadosScreenState extends State<ComunicadosScreen> {
  final _titulo = TextEditingController();
  final _corpo = TextEditingController();
  NotificacaoTipo _tipo = NotificacaoTipo.promocao;
  final Set<String> _selecionados = {};
  bool _enviando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _corpo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final clientes = store.clientes;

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
                    'Comunicados',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
              Text(
                'Envie promoção ou lembrete para clientes com app vinculado.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<NotificacaoTipo>(
                segments: const [
                  ButtonSegment(
                    value: NotificacaoTipo.promocao,
                    label: Text('Promoção'),
                    icon: Icon(Icons.local_offer_outlined),
                  ),
                  ButtonSegment(
                    value: NotificacaoTipo.lembrete,
                    label: Text('Lembrete'),
                    icon: Icon(Icons.notifications_outlined),
                  ),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() => _tipo = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titulo,
                decoration: const InputDecoration(labelText: 'Título'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _corpo,
                decoration: const InputDecoration(labelText: 'Mensagem'),
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Clientes', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() {
                      _selecionados
                        ..clear()
                        ..addAll(clientes.map((c) => c.id));
                    }),
                    child: const Text('Todos'),
                  ),
                  TextButton(
                    onPressed: () => setState(_selecionados.clear),
                    child: const Text('Limpar'),
                  ),
                ],
              ),
              ...clientes.map((c) {
                final temApp = c.userId != null && c.userId!.isNotEmpty;
                return CheckboxListTile(
                  value: _selecionados.contains(c.id),
                  onChanged: temApp
                      ? (v) => setState(() {
                            if (v == true) {
                              _selecionados.add(c.id);
                            } else {
                              _selecionados.remove(c.id);
                            }
                          })
                      : null,
                  title: Text(c.nome),
                  subtitle: Text(
                    temApp
                        ? '${c.placa} · recebe no app'
                        : '${c.placa} · sem login no app',
                  ),
                );
              }),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _enviando
                    ? null
                    : () async {
                        setState(() => _enviando = true);
                        final err = await store.enviarComunicado(
                          clienteIds: _selecionados.toList(),
                          titulo: _titulo.text,
                          corpo: _corpo.text,
                          tipo: _tipo,
                        );
                        if (!context.mounted) return;
                        setState(() => _enviando = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              err ?? 'Comunicado enviado aos selecionados.',
                            ),
                          ),
                        );
                        if (err == null) {
                          _titulo.clear();
                          _corpo.clear();
                          setState(_selecionados.clear);
                        }
                      },
                icon: const Icon(Icons.send),
                label: Text(_enviando ? 'Enviando...' : 'Enviar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
