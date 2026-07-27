import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final list = store.clientes.where((c) {
      final s = _q.toLowerCase();
      if (s.isEmpty) return true;
      return c.nome.toLowerCase().contains(s) ||
          c.placa.toLowerCase().contains(s) ||
          c.telefone.contains(s);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text('Clientes', style: Theme.of(context).textTheme.headlineSmall),
              ),
              FilledButton.icon(
                onPressed: () => _form(store),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Novo'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar nome, placa ou telefone',
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final c = list[i];
              return Material(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  onTap: () => _form(store, existing: c),
                  title: Text(c.nome),
                  subtitle: Text('${c.placa} · ${c.modelo}\n${c.telefone}'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _form(AppStore store, {Cliente? existing}) async {
    final nome = TextEditingController(text: existing?.nome ?? '');
    final telefone = TextEditingController(text: existing?.telefone ?? '');
    final email = TextEditingController(text: existing?.email ?? '');
    final placa = TextEditingController(text: existing?.placa ?? '');
    final modelo = TextEditingController(text: existing?.modelo ?? '');
    final obs = TextEditingController(text: existing?.observacoes ?? '');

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
                  existing == null ? 'Novo cliente' : 'Editar cliente',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextField(controller: nome, decoration: const InputDecoration(labelText: 'Nome')),
                const SizedBox(height: 10),
                TextField(controller: telefone, decoration: const InputDecoration(labelText: 'Telefone / WhatsApp')),
                const SizedBox(height: 10),
                TextField(controller: email, decoration: const InputDecoration(labelText: 'E-mail (opcional)')),
                const SizedBox(height: 10),
                TextField(controller: placa, decoration: const InputDecoration(labelText: 'Placa')),
                const SizedBox(height: 10),
                TextField(controller: modelo, decoration: const InputDecoration(labelText: 'Modelo')),
                const SizedBox(height: 10),
                TextField(controller: obs, decoration: const InputDecoration(labelText: 'Observações')),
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
    final err = await store.upsertCliente(Cliente(
      id: existing?.id ?? store.newId(),
      userId: existing?.userId,
      nome: nome.text.trim(),
      telefone: telefone.text.trim(),
      email: email.text.trim().isEmpty ? null : email.text.trim(),
      placa: placa.text.trim(),
      modelo: modelo.text.trim(),
      observacoes: obs.text.trim().isEmpty ? null : obs.text.trim(),
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Cliente salvo.')),
    );
  }
}
