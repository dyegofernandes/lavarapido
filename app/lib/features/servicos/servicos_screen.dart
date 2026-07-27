import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class ServicosScreen extends StatelessWidget {
  const ServicosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.servicos;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text('Serviços e preços', style: Theme.of(context).textTheme.headlineSmall),
              ),
              FilledButton.icon(
                onPressed: () => _form(context, store),
                icon: const Icon(Icons.add),
                label: const Text('Novo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = list[i];
              return Material(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  onTap: () => _form(context, store, existing: s),
                  title: Text(s.nome),
                  subtitle: Text(
                    '${s.descricao ?? ''}\n${s.duracaoMinutos} min · ${formatBrl(s.preco)}'
                        .trim(),
                  ),
                  isThreeLine: true,
                  trailing: Switch(
                    value: s.ativo,
                    onChanged: (v) {
                      s.ativo = v;
                      store.upsertServico(s);
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _form(BuildContext context, AppStore store, {Servico? existing}) async {
    final nome = TextEditingController(text: existing?.nome ?? '');
    final desc = TextEditingController(text: existing?.descricao ?? '');
    final dur = TextEditingController(text: '${existing?.duracaoMinutos ?? 60}');
    final preco = TextEditingController(text: existing != null ? existing.preco.toStringAsFixed(2) : '');

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgBottom,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Novo serviço' : 'Editar serviço',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextField(controller: nome, decoration: const InputDecoration(labelText: 'Nome')),
                const SizedBox(height: 10),
                TextField(controller: desc, decoration: const InputDecoration(labelText: 'Descrição')),
                const SizedBox(height: 10),
                TextField(
                  controller: dur,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Duração (minutos)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: preco,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Preço (R\$)'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Salvar'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (ok != true) return;
    await store.upsertServico(Servico(
      id: existing?.id ?? store.newId(),
      nome: nome.text.trim(),
      descricao: desc.text.trim().isEmpty ? null : desc.text.trim(),
      duracaoMinutos: int.tryParse(dur.text) ?? 60,
      preco: double.tryParse(preco.text.replaceAll(',', '.')) ?? 0,
      ativo: existing?.ativo ?? true,
    ));
  }
}
