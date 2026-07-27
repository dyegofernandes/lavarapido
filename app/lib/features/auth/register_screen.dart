import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/water_background.dart';
import '../../data/app_store.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _telefone = TextEditingController();
  final _placa = TextEditingController();
  final _modelo = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _password.dispose();
    _telefone.dispose();
    _placa.dispose();
    _modelo.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await context.read<AppStore>().registerCliente(
          nome: _nome.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          telefone: _telefone.text.trim(),
          placa: _placa.text.trim(),
          modelo: _modelo.text.trim(),
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      if (err.startsWith('OK_LOGIN:')) {
        final msg = err.substring('OK_LOGIN:'.length);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        context.go('/login');
        return;
      }
      setState(() => _error = err);
      return;
    }
    context.go('/cliente');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WaterBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Text(
                    'Criar conta',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(controller: _nome, decoration: const InputDecoration(labelText: 'Nome completo')),
              const SizedBox(height: 12),
              TextField(controller: _email, decoration: const InputDecoration(labelText: 'E-mail'), keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              TextField(controller: _password, decoration: const InputDecoration(labelText: 'Senha'), obscureText: true),
              const SizedBox(height: 12),
              TextField(controller: _telefone, decoration: const InputDecoration(labelText: 'Telefone / WhatsApp'), keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              TextField(controller: _placa, decoration: const InputDecoration(labelText: 'Placa')),
              const SizedBox(height: 12),
              TextField(controller: _modelo, decoration: const InputDecoration(labelText: 'Modelo do veículo')),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Color(0xFFC23B3B))),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: Text(_loading ? 'Salvando...' : 'Criar conta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
