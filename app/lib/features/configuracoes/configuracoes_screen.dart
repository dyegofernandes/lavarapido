import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets/brand_header.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';

class ConfiguracoesScreen extends StatefulWidget {
  const ConfiguracoesScreen({super.key});

  @override
  State<ConfiguracoesScreen> createState() => _ConfiguracoesScreenState();
}

class _ConfiguracoesScreenState extends State<ConfiguracoesScreen> {
  late TextEditingController _nome;
  late TextEditingController _whatsapp;
  late TextEditingController _endereco;
  late TextEditingController _msg;
  late TextEditingController _abertura;
  late TextEditingController _fechamento;
  late TextEditingController _slot;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = context.read<AppStore>().empresa;
    _nome = TextEditingController(text: e.nome);
    _whatsapp = TextEditingController(text: e.whatsapp ?? '');
    _endereco = TextEditingController(text: e.endereco ?? '');
    _msg = TextEditingController(text: e.mensagemBoasVindas ?? '');
    _abertura = TextEditingController(
      text:
          '${e.horaAbertura.inHours.toString().padLeft(2, '0')}:${(e.horaAbertura.inMinutes % 60).toString().padLeft(2, '0')}',
    );
    _fechamento = TextEditingController(
      text:
          '${e.horaFechamento.inHours.toString().padLeft(2, '0')}:${(e.horaFechamento.inMinutes % 60).toString().padLeft(2, '0')}',
    );
    _slot = TextEditingController(text: '${e.slotMinutos}');
  }

  @override
  void dispose() {
    _nome.dispose();
    _whatsapp.dispose();
    _endereco.dispose();
    _msg.dispose();
    _abertura.dispose();
    _fechamento.dispose();
    _slot.dispose();
    super.dispose();
  }

  Duration _parseHm(String v, Duration fallback) {
    final parts = v.split(':');
    if (parts.length < 2) return fallback;
    return Duration(
      hours: int.tryParse(parts[0]) ?? fallback.inHours,
      minutes: int.tryParse(parts[1]) ?? 0,
    );
  }

  Future<void> _pickLogo() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    final store = context.read<AppStore>();
    await store.uploadLogo(bytes, picked.name);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logo atualizada.')),
    );
  }

  Future<void> _salvar() async {
    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final atual = store.empresa;
    final cfg = EmpresaConfig(
      id: atual.id,
      nome: _nome.text.trim().isEmpty
          ? 'Pepedo Estética Automotiva'
          : _nome.text.trim(),
      logoUrl: atual.logoUrl,
      whatsapp: _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
      endereco: _endereco.text.trim().isEmpty ? null : _endereco.text.trim(),
      mensagemBoasVindas: _msg.text.trim().isEmpty ? null : _msg.text.trim(),
      horaAbertura: _parseHm(_abertura.text, atual.horaAbertura),
      horaFechamento: _parseHm(_fechamento.text, atual.horaFechamento),
      slotMinutos: int.tryParse(_slot.text) ?? 60,
    );
    final err = await store.salvarEmpresa(cfg);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Configurações salvas.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Configurações da empresa', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        Center(child: BrandHero(empresa: store.empresa)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickLogo,
          icon: const Icon(Icons.image_outlined),
          label: const Text('Alterar logo'),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _nome,
          decoration: const InputDecoration(labelText: 'Nome da empresa'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _whatsapp,
          decoration: const InputDecoration(labelText: 'WhatsApp comercial'),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _endereco,
          decoration: const InputDecoration(labelText: 'Endereço (opcional)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _msg,
          decoration: const InputDecoration(labelText: 'Mensagem de boas-vindas'),
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _abertura,
                decoration: const InputDecoration(labelText: 'Abertura (HH:mm)'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _fechamento,
                decoration: const InputDecoration(labelText: 'Fechamento (HH:mm)'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _slot,
          decoration: const InputDecoration(labelText: 'Duração do slot (minutos)'),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _saving ? null : _salvar,
          child: Text(_saving ? 'Salvando...' : 'Salvar'),
        ),
        const SizedBox(height: 20),
        Text('Gestão', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.campaign_outlined, color: AppColors.primary),
          title: const Text('Comunicados'),
          subtitle: const Text('Promoções e lembretes para clientes'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/admin/comunicados'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bar_chart_outlined, color: AppColors.primary),
          title: const Text('Relatórios'),
          subtitle: const Text('Arrecadação mensal consolidada'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/admin/relatorios'),
        ),
        const SizedBox(height: 12),
        Text(
          'Nome e logo aparecem no splash, login e área do cliente.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}
