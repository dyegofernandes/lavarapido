import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/notification_service.dart';
import '../models/models.dart';

class AppStore extends ChangeNotifier {
  AppStore();

  final _uuid = const Uuid();
  bool ready = false;
  String? error;
  Profile? currentUser;
  EmpresaConfig empresa = EmpresaConfig(
    id: 'empresa-1',
    nome: AppConstants.fallbackEmpresaNome,
    whatsapp: AppConstants.fallbackWhatsapp,
    mensagemBoasVindas: 'Bem-vindo à Pepedo Estética Automotiva!',
  );

  final List<Cliente> clientes = [];
  final List<Servico> servicos = [];
  final List<Agendamento> agendamentos = [];
  final List<FotoAgendamento> fotos = [];
  final List<BloqueioAgenda> bloqueios = [];
  final List<Disponibilidade> disponibilidades = [];
  final List<Notificacao> notificacoes = [];
  RealtimeChannel? _notifChannel;

  bool get isDemo => !AppConstants.useSupabase;
  bool get isLoggedIn => currentUser != null;
  bool get isAdmin => currentUser?.isAdmin ?? false;

  Future<void> init() async {
    try {
      if (AppConstants.useSupabase) {
        await Supabase.initialize(
          url: AppConstants.supabaseUrl,
          publishableKey: AppConstants.supabaseAnonKey,
        );
        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          await _loadProfile(session.user.id);
          await refreshAll();
          await _carregarNotificacoes();
          await _startNotifListener();
          await NotificationService.instance.registerTokenForUser(session.user.id);
        } else {
          await _loadEmpresaOnly();
        }
      } else {
        _seedDemo();
      }
      ready = true;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      _seedDemo();
      ready = true;
      notifyListeners();
    }
  }

  void _seedDemo() {
    empresa = EmpresaConfig(
      id: 'empresa-1',
      nome: AppConstants.fallbackEmpresaNome,
      whatsapp: AppConstants.fallbackWhatsapp,
      endereco: 'Goiânia - GO',
      mensagemBoasVindas: 'Estética automotiva com excelência.',
      horaAbertura: const Duration(hours: 8),
      horaFechamento: const Duration(hours: 18),
      slotMinutos: 60,
    );

    clientes
      ..clear()
      ..addAll([
        Cliente(
          id: 'c1',
          nome: 'Maria Souza',
          telefone: '11988887777',
          email: 'cliente@demo.com',
          placa: 'ABC1D23',
          modelo: 'Honda Civic',
          userId: 'user-cliente',
        ),
        Cliente(
          id: 'c2',
          nome: 'João Pereira',
          telefone: '11977776666',
          placa: 'XYZ9K88',
          modelo: 'VW Gol',
        ),
      ]);

    servicos
      ..clear()
      ..addAll([
        Servico(
          id: 's1',
          nome: 'Lavagem simples',
          descricao: 'Externa com shampoo neutro',
          duracaoMinutos: 30,
          preco: 40,
        ),
        Servico(
          id: 's2',
          nome: 'Lavagem completa',
          descricao: 'Externa + aspiração interna',
          duracaoMinutos: 60,
          preco: 70,
        ),
        Servico(
          id: 's3',
          nome: 'Higienização interna',
          descricao: 'Bancos e painéis',
          duracaoMinutos: 90,
          preco: 120,
        ),
        Servico(
          id: 's4',
          nome: 'Polimento',
          descricao: 'Remoção de riscos leves',
          duracaoMinutos: 120,
          preco: 220,
          ativo: true,
        ),
      ]);

    final now = DateTime.now();
    final today10 = DateTime(now.year, now.month, now.day, 10);
    final today14 = DateTime(now.year, now.month, now.day, 14);

    agendamentos
      ..clear()
      ..addAll([
        Agendamento(
          id: 'a1',
          clienteId: 'c1',
          servicoId: 's2',
          inicio: today10,
          fim: today10.add(const Duration(hours: 1)),
          status: AgendamentoStatus.emAndamento,
          criadoPor: 'user-admin',
        ),
        Agendamento(
          id: 'a2',
          clienteId: 'c2',
          servicoId: 's1',
          inicio: today14,
          fim: today14.add(const Duration(minutes: 30)),
          status: AgendamentoStatus.agendado,
          criadoPor: 'user-admin',
        ),
      ]);

    fotos.clear();
    bloqueios.clear();

    // Demo: sem horários liberados — admin libera no calendário.
    disponibilidades.clear();
  }

  Future<void> _loadProfile(String userId) async {
    final row = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return;
    currentUser = Profile(
      id: userId,
      role: row['role'] == 'admin' ? UserRole.admin : UserRole.cliente,
      nome: row['nome'] as String? ?? '',
      telefone: row['telefone'] as String? ?? '',
      email: Supabase.instance.client.auth.currentUser?.email ?? '',
    );
  }

  Future<void> _loadEmpresaOnly() async {
    final row = await Supabase.instance.client
        .from('empresa_config')
        .select()
        .limit(1)
        .maybeSingle();
    if (row != null) empresa = _empresaFromRow(row);
  }

  EmpresaConfig _empresaFromRow(Map<String, dynamic> row) {
    Duration parseTime(dynamic v) {
      final s = v.toString();
      final parts = s.split(':');
      return Duration(
        hours: int.parse(parts[0]),
        minutes: int.parse(parts[1]),
      );
    }

    return EmpresaConfig(
      id: row['id'] as String,
      nome: row['nome'] as String,
      logoUrl: row['logo_url'] as String?,
      whatsapp: row['whatsapp'] as String?,
      endereco: row['endereco'] as String?,
      mensagemBoasVindas: row['mensagem_boas_vindas'] as String?,
      horaAbertura: parseTime(row['hora_abertura'] ?? '08:00'),
      horaFechamento: parseTime(row['hora_fechamento'] ?? '18:00'),
      slotMinutos: (row['slot_minutos'] as num?)?.toInt() ?? 60,
    );
  }

  Future<void> refreshAll() async {
    if (isDemo || !AppConstants.useSupabase) return;
    final client = Supabase.instance.client;
    await _loadEmpresaOnly();

    final clientesRows = await client.from('clientes').select();
    clientes
      ..clear()
      ..addAll((clientesRows as List).map((r) => Cliente(
            id: r['id'] as String,
            userId: r['user_id'] as String?,
            nome: r['nome'] as String,
            telefone: r['telefone'] as String,
            email: r['email'] as String?,
            placa: r['placa'] as String,
            modelo: r['modelo'] as String,
            observacoes: r['observacoes'] as String?,
          )));

    final servicosRows = await client.from('servicos').select();
    servicos
      ..clear()
      ..addAll((servicosRows as List).map((r) => Servico(
            id: r['id'] as String,
            nome: r['nome'] as String,
            descricao: r['descricao'] as String?,
            duracaoMinutos: (r['duracao_minutos'] as num).toInt(),
            preco: (r['preco'] as num).toDouble(),
            ativo: r['ativo'] as bool? ?? true,
          )));

    final agRows = await client.from('agendamentos').select();
    agendamentos
      ..clear()
      ..addAll((agRows as List).map((r) => Agendamento(
            id: r['id'] as String,
            clienteId: r['cliente_id'] as String,
            servicoId: r['servico_id'] as String,
            inicio: DateTime.parse(r['inicio'] as String).toLocal(),
            fim: DateTime.parse(r['fim'] as String).toLocal(),
            status: agendamentoStatusFromDb(r['status'] as String),
            criadoPor: r['criado_por'] as String?,
            observacoes: r['observacoes'] as String?,
            pagamentoStatus: r['pagamento_status'] as String?,
            pagoEm: r['pago_em'] != null
                ? DateTime.tryParse(r['pago_em'].toString())
                : null,
            pagarEm: r['pagar_em'] != null
                ? DateTime.tryParse(r['pagar_em'].toString())
                : null,
          )));

    final fotoRows = await client.from('fotos_agendamento').select();
    fotos
      ..clear()
      ..addAll((fotoRows as List).map((r) => FotoAgendamento(
            id: r['id'] as String,
            agendamentoId: r['agendamento_id'] as String,
            tipo: switch (r['tipo'] as String) {
              'depois' => FotoTipo.depois,
              'outro' => FotoTipo.outro,
              _ => FotoTipo.antes,
            },
            url: r['url'] as String,
          )));

    final bloqRows = await client.from('bloqueios_agenda').select();
    bloqueios
      ..clear()
      ..addAll((bloqRows as List).map((r) => BloqueioAgenda(
            id: r['id'] as String,
            inicio: DateTime.parse(r['inicio'] as String).toLocal(),
            fim: DateTime.parse(r['fim'] as String).toLocal(),
            motivo: r['motivo'] as String?,
          )));

    final dispRows = await client.from('disponibilidade').select();
    disponibilidades
      ..clear()
      ..addAll((dispRows as List).where((r) => r['data'] != null).map((r) {
            final horaStr = r['hora'].toString();
            final parts = horaStr.split(':');
            final data = DateTime.parse(r['data'].toString());
            return Disponibilidade(
              id: r['id'] as String,
              data: DateTime(data.year, data.month, data.day),
              hora: Duration(
                hours: int.parse(parts[0]),
                minutes: int.parse(parts[1]),
              ),
              ativo: r['ativo'] as bool? ?? true,
            );
          }));

    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    error = null;
    if (isDemo) {
      final e = email.trim().toLowerCase();
      if (e == 'admin@demo.com' && password == '123456') {
        currentUser = Profile(
          id: 'user-admin',
          role: UserRole.admin,
          nome: 'Admin Demo',
          telefone: empresa.whatsapp ?? '',
          email: e,
        );
        notifyListeners();
        return null;
      }
      if (e == 'cliente@demo.com' && password == '123456') {
        currentUser = Profile(
          id: 'user-cliente',
          role: UserRole.cliente,
          nome: 'Maria Souza',
          telefone: '11988887777',
          email: e,
        );
        notifyListeners();
        return null;
      }
      return 'Use admin@demo.com ou cliente@demo.com / 123456';
    }

    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      await _loadProfile(res.user!.id);
      await refreshAll();
      await _carregarNotificacoes();
      await _startNotifListener();
      await NotificationService.instance.registerTokenForUser(res.user!.id);
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> registerCliente({
    required String nome,
    required String email,
    required String password,
    required String telefone,
    required String placa,
    required String modelo,
  }) async {
    if (isDemo) {
      final id = _uuid.v4();
      currentUser = Profile(
        id: id,
        role: UserRole.cliente,
        nome: nome,
        telefone: telefone,
        email: email,
      );
      clientes.add(Cliente(
        id: _uuid.v4(),
        userId: id,
        nome: nome,
        telefone: telefone,
        email: email,
        placa: normalizePlaca(placa),
        modelo: modelo,
      ));
      notifyListeners();
      return null;
    }

    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'nome': nome,
          'role': 'cliente',
          'telefone': telefone,
          'placa': normalizePlaca(placa),
          'modelo': modelo,
        },
      );
      final user = res.user;
      if (user == null) {
        return 'Não foi possível criar a conta. Tente novamente.';
      }

      // Se houver sessão (confirmação de e-mail desligada), tenta insert;
      // senão o trigger handle_new_user já cria o cliente.
      final session = res.session ?? Supabase.instance.client.auth.currentSession;
      if (session != null) {
        try {
          final existing = await Supabase.instance.client
              .from('clientes')
              .select('id')
              .eq('user_id', user.id)
              .maybeSingle();
          if (existing == null) {
            await Supabase.instance.client.from('clientes').insert({
              'user_id': user.id,
              'nome': nome,
              'telefone': telefone,
              'email': email.trim(),
              'placa': normalizePlaca(placa),
              'modelo': modelo,
            });
          }
        } catch (_) {
          // Trigger já pode ter criado; segue o fluxo.
        }
        await _loadProfile(user.id);
        await refreshAll();
        await _carregarNotificacoes();
        await _startNotifListener();
        notifyListeners();
        return null;
      }

      // Sem sessão (confirmação de e-mail ligada): trigger já criou o cliente.
      return 'OK_LOGIN:Conta criada! Confirme o e-mail (se pedido) e faça login.';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> logout() async {
    await _stopNotifListener();
    if (!isDemo && AppConstants.useSupabase) {
      await Supabase.instance.client.auth.signOut();
    }
    currentUser = null;
    notificacoes.clear();
    notifyListeners();
  }

  Cliente? clienteById(String id) {
    try {
      return clientes.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  Servico? servicoById(String id) {
    try {
      return servicos.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  Agendamento? agendamentoById(String id) {
    try {
      return agendamentos.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  Cliente? clienteDoUsuario() {
    if (currentUser == null) return null;
    try {
      return clientes.firstWhere((c) => c.userId == currentUser!.id);
    } catch (_) {
      return null;
    }
  }

  List<Agendamento> agendamentosDoDia(DateTime day) {
    return agendamentos.where((a) {
      return a.inicio.year == day.year &&
          a.inicio.month == day.month &&
          a.inicio.day == day.day &&
          a.status != AgendamentoStatus.cancelado;
    }).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }

  List<Agendamento> agendamentosDoCliente(String clienteId) {
    return agendamentos.where((a) => a.clienteId == clienteId).toList()
      ..sort((a, b) => b.inicio.compareTo(a.inicio));
  }

  Agendamento? proximoDoCliente(String clienteId) {
    final now = DateTime.now();
    final list = agendamentos.where((a) {
      return a.clienteId == clienteId &&
          a.status != AgendamentoStatus.cancelado &&
          a.status != AgendamentoStatus.entregue &&
          !a.fim.isBefore(now.subtract(const Duration(hours: 2)));
    }).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
    return list.isEmpty ? null : list.first;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool diaEstaAberto(DateTime day) {
    final d = _dateOnly(day);
    return disponibilidades.any((x) => x.ativo && _sameDay(x.data, d));
  }

  bool horarioEstaDisponivel(DateTime inicio) {
    final d = _dateOnly(inicio);
    final mins = inicio.hour * 60 + inicio.minute;
    return disponibilidades.any(
      (x) =>
          x.ativo &&
          _sameDay(x.data, d) &&
          x.hora.inMinutes == mins,
    );
  }

  /// Próximo dia (a partir de [from]) que tem horários liberados.
  DateTime? proximoDiaAberto({DateTime? from, int maxDays = 120}) {
    var cursor = _dateOnly(from ?? DateTime.now());
    for (var i = 0; i <= maxDays; i++) {
      final d = cursor.add(Duration(days: i));
      if (diaEstaAberto(d)) return d;
    }
    return null;
  }

  DateTime ultimaDataLiberada() {
    if (disponibilidades.isEmpty) {
      return DateTime.now().add(const Duration(days: 60));
    }
    var max = disponibilidades.first.dataOnly;
    for (final d in disponibilidades) {
      if (d.dataOnly.isAfter(max)) max = d.dataOnly;
    }
    final floor = DateTime.now().add(const Duration(days: 30));
    return max.isAfter(floor) ? max : floor;
  }

  List<DateTime> slotsLivres(DateTime day, {int? duracaoMinutos}) {
    // Só gera slots se a DATA foi liberada em "Horários".
    if (!diaEstaAberto(day)) return [];

    final dur = duracaoMinutos ?? empresa.slotMinutos;
    final d = _dateOnly(day);
    final horarios = disponibilidades
        .where((x) => x.ativo && _sameDay(x.data, d))
        .toList()
      ..sort((a, b) => a.hora.compareTo(b.hora));

    final now = DateTime.now();
    final result = <DateTime>[];
    for (final x in horarios) {
      final inicio = d.add(x.hora);
      final fim = inicio.add(Duration(minutes: dur));
      if (!inicio.isBefore(now) && !_conflita(inicio, fim)) {
        result.add(inicio);
      }
    }
    return result;
  }

  List<Disponibilidade> disponibilidadesDoDia(DateTime day) {
    final d = _dateOnly(day);
    return disponibilidades.where((x) => _sameDay(x.data, d)).toList()
      ..sort((a, b) => a.hora.compareTo(b.hora));
  }

  /// Datas futuras (ou hoje) que já foram liberadas, ordenadas.
  List<DateTime> datasLiberadas() {
    final hoje = _dateOnly(DateTime.now());
    final set = <DateTime>{};
    for (final d in disponibilidades) {
      if (d.ativo && !d.dataOnly.isBefore(hoje)) {
        set.add(d.dataOnly);
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  String _horaSql(Duration hora) =>
      '${hora.inHours.toString().padLeft(2, '0')}:${(hora.inMinutes % 60).toString().padLeft(2, '0')}:00';

  String _dataSql(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Libera [dias] × [horas] de uma vez (só após o admin salvar).
  Future<String?> salvarDisponibilidades({
    required List<DateTime> dias,
    required List<Duration> horas,
  }) async {
    if (!isAdmin) return 'Somente admin.';
    if (dias.isEmpty) return 'Selecione pelo menos um dia no calendário.';
    if (horas.isEmpty) return 'Adicione pelo menos um horário.';

    final criados = <Disponibilidade>[];
    for (final raw in dias) {
      final data = _dateOnly(raw);
      for (final hora in horas) {
        final exists = disponibilidades.any(
          (d) =>
              _sameDay(d.data, data) &&
              d.hora.inMinutes == hora.inMinutes &&
              d.ativo,
        );
        if (exists) continue;
        final id = _uuid.v4();
        final item = Disponibilidade(id: id, data: data, hora: hora);
        criados.add(item);
        disponibilidades.add(item);
      }
    }

    if (criados.isEmpty) {
      return 'Esses dias/horários já estavam liberados.';
    }

    if (!isDemo) {
      try {
        await Supabase.instance.client.from('disponibilidade').insert([
          for (final item in criados)
            {
              'id': item.id,
              'data': _dataSql(item.data),
              'dia_semana': item.data.weekday % 7,
              'hora': _horaSql(item.hora),
              'ativo': true,
            },
        ]);
      } catch (e) {
        for (final item in criados) {
          disponibilidades.removeWhere((d) => d.id == item.id);
        }
        return e.toString();
      }
    }
    notifyListeners();
    return null;
  }

  Future<String?> removerDisponibilidade(String id) async {
    if (!isAdmin) return 'Somente admin.';
    disponibilidades.removeWhere((d) => d.id == id);
    if (!isDemo) {
      await Supabase.instance.client.from('disponibilidade').delete().eq('id', id);
    }
    notifyListeners();
    return null;
  }

  Future<String?> limparDiaLiberado(DateTime day) async {
    if (!isAdmin) return 'Somente admin.';
    final d = _dateOnly(day);
    final ids = disponibilidades
        .where((x) => _sameDay(x.data, d))
        .map((x) => x.id)
        .toList();
    disponibilidades.removeWhere((x) => _sameDay(x.data, d));
    if (!isDemo && ids.isNotEmpty) {
      await Supabase.instance.client.from('disponibilidade').delete().inFilter('id', ids);
    }
    notifyListeners();
    return null;
  }

  bool _conflita(DateTime inicio, DateTime fim, {String? ignoreId}) {
    for (final a in agendamentos) {
      if (ignoreId != null && a.id == ignoreId) continue;
      if (a.status == AgendamentoStatus.cancelado) continue;
      final overlap = inicio.isBefore(a.fim) && fim.isAfter(a.inicio);
      if (overlap) return true;
    }
    for (final b in bloqueios) {
      final overlap = inicio.isBefore(b.fim) && fim.isAfter(b.inicio);
      if (overlap) return true;
    }
    return false;
  }

  Future<String?> salvarEmpresa(EmpresaConfig config) async {
    if (!isAdmin) return 'Somente admin pode alterar a empresa.';
    empresa = config;
    if (!isDemo) {
      await Supabase.instance.client.from('empresa_config').upsert({
        'id': config.id,
        'nome': config.nome,
        'logo_url': config.logoUrl,
        'whatsapp': config.whatsapp,
        'endereco': config.endereco,
        'mensagem_boas_vindas': config.mensagemBoasVindas,
        'hora_abertura':
            '${config.horaAbertura.inHours.toString().padLeft(2, '0')}:${(config.horaAbertura.inMinutes % 60).toString().padLeft(2, '0')}:00',
        'hora_fechamento':
            '${config.horaFechamento.inHours.toString().padLeft(2, '0')}:${(config.horaFechamento.inMinutes % 60).toString().padLeft(2, '0')}:00',
        'slot_minutos': config.slotMinutos,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    notifyListeners();
    return null;
  }

  Future<String?> uploadLogo(Uint8List bytes, String filename) async {
    if (!isAdmin) return 'Somente admin.';
    if (isDemo) {
      // Em demo, guarda como data URI simples não — usamos marker local
      empresa = empresa.copyWith(logoUrl: 'demo-logo:$filename');
      notifyListeners();
      return null;
    }
    final path = 'empresa/${DateTime.now().millisecondsSinceEpoch}_$filename';
    await Supabase.instance.client.storage.from('logos').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    final url =
        Supabase.instance.client.storage.from('logos').getPublicUrl(path);
    empresa = empresa.copyWith(logoUrl: url);
    await salvarEmpresa(empresa);
    return null;
  }

  Future<String?> upsertCliente(Cliente c) async {
    if (!isAdmin && !isDemo) {
      return 'Sem permissão. Seu usuário precisa ser admin no Supabase (profiles.role = admin).';
    }
    c.placa = normalizePlaca(c.placa);
    final idx = clientes.indexWhere((x) => x.id == c.id);
    final existed = idx >= 0;
    if (existed) {
      clientes[idx] = c;
    } else {
      clientes.add(c);
    }
    if (!isDemo) {
      try {
        await Supabase.instance.client.from('clientes').upsert({
          'id': c.id,
          'user_id': c.userId,
          'nome': c.nome,
          'telefone': c.telefone,
          'email': c.email,
          'placa': c.placa,
          'modelo': c.modelo,
          'observacoes': c.observacoes,
        });
      } on PostgrestException catch (e) {
        if (!existed) clientes.removeWhere((x) => x.id == c.id);
        if (e.code == '42501' ||
            (e.message.toLowerCase().contains('permission') ||
                e.message.toLowerCase().contains('row-level security'))) {
          return 'Permissão negada pelo banco. Rode migration_fix_admin_clientes.sql e entre de novo.';
        }
        return e.message;
      } catch (e) {
        if (!existed) clientes.removeWhere((x) => x.id == c.id);
        return e.toString();
      }
    }
    notifyListeners();
    return null;
  }

  Future<String?> upsertServico(Servico s) async {
    final idx = servicos.indexWhere((x) => x.id == s.id);
    if (idx >= 0) {
      servicos[idx] = s;
    } else {
      servicos.add(s);
    }
    if (!isDemo) {
      await Supabase.instance.client.from('servicos').upsert({
        'id': s.id,
        'nome': s.nome,
        'descricao': s.descricao,
        'duracao_minutos': s.duracaoMinutos,
        'preco': s.preco,
        'ativo': s.ativo,
      });
    }
    notifyListeners();
    return null;
  }

  Future<String?> criarAgendamento({
    required String clienteId,
    required String servicoId,
    required DateTime inicio,
    String? observacoes,
  }) async {
    final servico = servicoById(servicoId);
    if (servico == null) return 'Serviço inválido.';

    if (!diaEstaAberto(inicio)) {
      return 'Este dia não está liberado na agenda. Escolha outro dia.';
    }
    if (!horarioEstaDisponivel(inicio)) {
      return 'Este horário não foi cadastrado pelo lava-rápido.';
    }

    final fim = inicio.add(Duration(minutes: servico.duracaoMinutos));
    if (_conflita(inicio, fim)) {
      return 'Horário indisponível. Escolha outro slot.';
    }
    final id = _uuid.v4();
    final ag = Agendamento(
      id: id,
      clienteId: clienteId,
      servicoId: servicoId,
      inicio: inicio,
      fim: fim,
      status: AgendamentoStatus.agendado,
      criadoPor: currentUser?.id,
      observacoes: observacoes,
    );
    agendamentos.add(ag);
    if (!isDemo) {
      await Supabase.instance.client.from('agendamentos').insert({
        'id': id,
        'cliente_id': clienteId,
        'servico_id': servicoId,
        'inicio': inicio.toUtc().toIso8601String(),
        'fim': fim.toUtc().toIso8601String(),
        'status': 'agendado',
        'criado_por': currentUser?.id,
        'observacoes': observacoes,
      });
    }
    notifyListeners();
    return null;
  }

  Future<String?> atualizarStatus(
    String agendamentoId,
    AgendamentoStatus status, {
    String? pagamentoStatus,
    DateTime? pagoEm,
    DateTime? pagarEm,
  }) async {
    if (!isAdmin) return 'Somente admin altera status.';
    final ag = agendamentoById(agendamentoId);
    if (ag == null) return 'Agendamento não encontrado.';
    ag.status = status;
    if (status == AgendamentoStatus.entregue) {
      if (pagamentoStatus != null) ag.pagamentoStatus = pagamentoStatus;
      if (pagoEm != null) ag.pagoEm = pagoEm;
      if (pagarEm != null) ag.pagarEm = pagarEm;
      // Se entregou sem informar, marca pendente
      ag.pagamentoStatus ??= 'pendente';
    }
    if (!isDemo) {
      final payload = <String, dynamic>{
        'status': status.dbValue,
      };
      if (status == AgendamentoStatus.entregue) {
        payload['pagamento_status'] = ag.pagamentoStatus;
        payload['pago_em'] = ag.pagoEm?.toIso8601String().split('T').first;
        payload['pagar_em'] = ag.pagarEm?.toIso8601String().split('T').first;
      }
      await Supabase.instance.client
          .from('agendamentos')
          .update(payload)
          .eq('id', agendamentoId);
    }
    await _notificarStatusLavagem(ag, status);
    notifyListeners();
    return null;
  }

  Future<String?> registrarPagamento({
    required String agendamentoId,
    required String pagamentoStatus,
    DateTime? pagoEm,
    DateTime? pagarEm,
  }) async {
    if (!isAdmin) return 'Somente admin.';
    final ag = agendamentoById(agendamentoId);
    if (ag == null) return 'Agendamento não encontrado.';
    ag.pagamentoStatus = pagamentoStatus;
    ag.pagoEm = pagoEm;
    ag.pagarEm = pagarEm;
    if (!isDemo) {
      await Supabase.instance.client.from('agendamentos').update({
        'pagamento_status': pagamentoStatus,
        'pago_em': pagoEm?.toIso8601String().split('T').first,
        'pagar_em': pagarEm?.toIso8601String().split('T').first,
      }).eq('id', agendamentoId);
    }
    notifyListeners();
    return null;
  }

  String _mensagemStatus(AgendamentoStatus status, Cliente? cliente) {
    final nome = cliente?.nome.split(' ').first ?? 'cliente';
    final placa = cliente?.placa ?? '';
    return switch (status) {
      AgendamentoStatus.agendado =>
        'Olá $nome! Sua lavagem ($placa) está agendada.',
      AgendamentoStatus.emAndamento =>
        'Olá $nome! Já iniciamos a lavagem do seu veículo ($placa).',
      AgendamentoStatus.pronto =>
        'Olá $nome! Seu carro ($placa) já está pronto para retirada.',
      AgendamentoStatus.entregue =>
        'Olá $nome! Lavagem concluída e veículo entregue. Obrigado!',
      AgendamentoStatus.cancelado =>
        'Olá $nome! Sua lavagem ($placa) foi cancelada.',
    };
  }

  Future<void> _notificarStatusLavagem(
    Agendamento ag,
    AgendamentoStatus status,
  ) async {
    final cliente = clienteById(ag.clienteId);
    final userId = cliente?.userId;
    if (userId == null || userId.isEmpty) return;
    final titulo = 'Status: ${status.label}';
    final corpo = _mensagemStatus(status, cliente);
    await _criarNotificacao(
      userId: userId,
      titulo: titulo,
      corpo: corpo,
      tipo: NotificacaoTipo.status,
      agendamentoId: ag.id,
    );
  }

  Future<void> _criarNotificacao({
    required String userId,
    required String titulo,
    required String corpo,
    required NotificacaoTipo tipo,
    String? agendamentoId,
  }) async {
    final id = _uuid.v4();
    final n = Notificacao(
      id: id,
      userId: userId,
      titulo: titulo,
      corpo: corpo,
      tipo: tipo,
      agendamentoId: agendamentoId,
      createdAt: DateTime.now(),
    );
    if (isDemo) {
      if (currentUser?.id == userId) {
        notificacoes.insert(0, n);
        await NotificationService.instance.show(title: titulo, body: corpo);
      }
      notifyListeners();
      return;
    }
    await Supabase.instance.client.from('notificacoes').insert({
      'id': id,
      'user_id': userId,
      'titulo': titulo,
      'corpo': corpo,
      'tipo': tipo.dbValue,
      'agendamento_id': agendamentoId,
      'lida': false,
    });
    // Push remoto → popup no celular (mesmo com app fechado, se FCM estiver ok)
    await NotificationService.instance.requestRemotePush(
      userId: userId,
      title: titulo,
      body: corpo,
    );
  }

  Future<String?> enviarComunicado({
    required List<String> clienteIds,
    required String titulo,
    required String corpo,
    required NotificacaoTipo tipo,
  }) async {
    if (!isAdmin) return 'Somente admin.';
    if (clienteIds.isEmpty) return 'Selecione ao menos um cliente.';
    if (titulo.trim().isEmpty || corpo.trim().isEmpty) {
      return 'Preencha título e mensagem.';
    }
    var enviados = 0;
    for (final cid in clienteIds) {
      final c = clienteById(cid);
      final uid = c?.userId;
      if (uid == null || uid.isEmpty) continue;
      await _criarNotificacao(
        userId: uid,
        titulo: titulo.trim(),
        corpo: corpo.trim(),
        tipo: tipo,
      );
      enviados++;
    }
    if (enviados == 0) {
      return 'Nenhum cliente selecionado tem app vinculado (user_id). Cadastre com login ou vincule o usuário.';
    }
    notifyListeners();
    return null;
  }

  Future<void> _carregarNotificacoes() async {
    if (currentUser == null) return;
    if (isDemo) return;
    final rows = await Supabase.instance.client
        .from('notificacoes')
        .select()
        .eq('user_id', currentUser!.id)
        .order('created_at', ascending: false)
        .limit(50);
    notificacoes
      ..clear()
      ..addAll((rows as List).map(_notifFromRow));
  }

  Notificacao _notifFromRow(dynamic r) {
    return Notificacao(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      titulo: r['titulo'] as String,
      corpo: r['corpo'] as String,
      tipo: NotificacaoTipoX.fromDb(r['tipo'] as String? ?? 'geral'),
      agendamentoId: r['agendamento_id'] as String?,
      lida: r['lida'] as bool? ?? false,
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    );
  }

  Future<void> _startNotifListener() async {
    await _stopNotifListener();
    if (isDemo || currentUser == null || !AppConstants.useSupabase) return;
    _notifChannel = Supabase.instance.client
        .channel('notificacoes-${currentUser!.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notificacoes',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: currentUser!.id,
          ),
          callback: (payload) {
            final n = _notifFromRow(payload.newRecord);
            notificacoes.insert(0, n);
            NotificationService.instance.show(title: n.titulo, body: n.corpo);
            notifyListeners();
          },
        )
        .subscribe();
  }

  Future<void> _stopNotifListener() async {
    if (_notifChannel != null) {
      await Supabase.instance.client.removeChannel(_notifChannel!);
      _notifChannel = null;
    }
  }

  Future<void> marcarNotificacaoLida(String id) async {
    final idx = notificacoes.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    notificacoes[idx].lida = true;
    if (!isDemo) {
      await Supabase.instance.client
          .from('notificacoes')
          .update({'lida': true}).eq('id', id);
    }
    notifyListeners();
  }

  int get notificacoesNaoLidas =>
      notificacoes.where((n) => !n.lida).length;

  /// Relatório consolidado por mês (lavagens entregues/prontas).
  List<RelatorioMensal> relatorioMensalArrecadacao() {
    final map = <String, RelatorioMensal>{};
    for (final a in agendamentos) {
      if (a.status != AgendamentoStatus.entregue &&
          a.status != AgendamentoStatus.pronto) {
        continue;
      }
      final s = servicoById(a.servicoId);
      final preco = s?.preco ?? 0;
      final key = '${a.inicio.year}-${a.inicio.month}';
      final pago = a.estaPago ? preco : 0.0;
      final aReceber = (!a.estaPago && a.status == AgendamentoStatus.entregue)
          ? preco
          : 0.0;
      final atual = map[key];
      if (atual == null) {
        map[key] = RelatorioMensal(
          ano: a.inicio.year,
          mes: a.inicio.month,
          quantidade: 1,
          total: preco,
          totalPago: pago,
          totalAReceber: aReceber,
        );
      } else {
        map[key] = RelatorioMensal(
          ano: atual.ano,
          mes: atual.mes,
          quantidade: atual.quantidade + 1,
          total: atual.total + preco,
          totalPago: atual.totalPago + pago,
          totalAReceber: atual.totalAReceber + aReceber,
        );
      }
    }
    final list = map.values.toList()
      ..sort((a, b) {
        final c = b.ano.compareTo(a.ano);
        return c != 0 ? c : b.mes.compareTo(a.mes);
      });
    return list;
  }

  double get arrecadacaoTotal =>
      relatorioMensalArrecadacao().fold(0.0, (p, e) => p + e.total);

  double get totalRecebidoConta =>
      relatorioMensalArrecadacao().fold(0.0, (p, e) => p + e.totalPago);

  double get totalAReceber =>
      relatorioMensalArrecadacao().fold(0.0, (p, e) => p + e.totalAReceber);

  List<Agendamento> get agendamentosAReceber {
    return agendamentos
        .where(
          (a) =>
              a.status == AgendamentoStatus.entregue &&
              a.pagamentoStatus != 'pago',
        )
        .toList()
      ..sort((a, b) {
        final da = a.pagarEm ?? a.inicio;
        final db = b.pagarEm ?? b.inicio;
        return da.compareTo(db);
      });
  }

  int get lavagensConcluidasTotal =>
      relatorioMensalArrecadacao().fold(0, (p, e) => p + e.quantidade);

  List<int> anosComLavagens() {
    final anos = <int>{};
    for (final a in agendamentos) {
      if (a.status == AgendamentoStatus.cancelado) continue;
      anos.add(a.inicio.year);
    }
    anos.add(DateTime.now().year);
    final list = anos.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  /// Quantidade de lavagens (não canceladas) por mês no [ano] (índice 1..12).
  List<int> lavagensPorMes(int ano) {
    final counts = List<int>.filled(13, 0);
    for (final a in agendamentos) {
      if (a.inicio.year != ano) continue;
      if (a.status == AgendamentoStatus.cancelado) continue;
      counts[a.inicio.month]++;
    }
    return counts;
  }

  /// Faturamento (pronto/entregue) por mês no [ano].
  List<double> faturamentoPorMes(int ano) {
    final totals = List<double>.filled(13, 0);
    for (final a in agendamentos) {
      if (a.inicio.year != ano) continue;
      if (a.status != AgendamentoStatus.entregue &&
          a.status != AgendamentoStatus.pronto) {
        continue;
      }
      totals[a.inicio.month] += servicoById(a.servicoId)?.preco ?? 0;
    }
    return totals;
  }

  /// Quantidade por tipo de serviço no [ano].
  Map<String, int> lavagensPorTipo(int ano) {
    final map = <String, int>{};
    for (final a in agendamentos) {
      if (a.inicio.year != ano) continue;
      if (a.status == AgendamentoStatus.cancelado) continue;
      final nome = servicoById(a.servicoId)?.nome ?? 'Outros';
      map[nome] = (map[nome] ?? 0) + 1;
    }
    return map;
  }

  ({int visitas, double gasto}) extratoCliente(String clienteId) {
    var visitas = 0;
    var gasto = 0.0;
    for (final a in agendamentosDoCliente(clienteId)) {
      if (a.status == AgendamentoStatus.cancelado) continue;
      if (a.status == AgendamentoStatus.entregue ||
          a.status == AgendamentoStatus.pronto) {
        visitas++;
        gasto += servicoById(a.servicoId)?.preco ?? 0;
      }
    }
    return (visitas: visitas, gasto: gasto);
  }

  Future<String?> cancelarAgendamento(String id) =>
      atualizarStatus(id, AgendamentoStatus.cancelado);

  Future<String?> remarcar(String id, DateTime novoInicio) async {
    final ag = agendamentoById(id);
    if (ag == null) return 'Agendamento não encontrado.';
    final servico = servicoById(ag.servicoId);
    if (servico == null) return 'Serviço inválido.';
    final fim = novoInicio.add(Duration(minutes: servico.duracaoMinutos));
    if (_conflita(novoInicio, fim, ignoreId: id)) {
      return 'Horário indisponível.';
    }
    ag.inicio = novoInicio;
    ag.fim = fim;
    if (!isDemo) {
      await Supabase.instance.client.from('agendamentos').update({
        'inicio': novoInicio.toUtc().toIso8601String(),
        'fim': fim.toUtc().toIso8601String(),
      }).eq('id', id);
    }
    notifyListeners();
    return null;
  }

  Future<String?> adicionarBloqueio(DateTime inicio, DateTime fim, String? motivo) async {
    if (!isAdmin) return 'Somente admin.';
    final b = BloqueioAgenda(
      id: _uuid.v4(),
      inicio: inicio,
      fim: fim,
      motivo: motivo,
    );
    bloqueios.add(b);
    if (!isDemo) {
      await Supabase.instance.client.from('bloqueios_agenda').insert({
        'id': b.id,
        'inicio': inicio.toUtc().toIso8601String(),
        'fim': fim.toUtc().toIso8601String(),
        'motivo': motivo,
      });
    }
    notifyListeners();
    return null;
  }

  List<FotoAgendamento> fotosDo(String agendamentoId) =>
      fotos.where((f) => f.agendamentoId == agendamentoId).toList();

  Future<String?> adicionarFoto({
    required String agendamentoId,
    required FotoTipo tipo,
    required Uint8List bytes,
    required String filename,
  }) async {
    String url;
    if (isDemo) {
      url = 'demo-foto:$filename';
    } else {
      final path =
          '$agendamentoId/${DateTime.now().millisecondsSinceEpoch}_$filename';
      await Supabase.instance.client.storage
          .from('fotos-carros')
          .uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true));
      url = Supabase.instance.client.storage
          .from('fotos-carros')
          .getPublicUrl(path);
    }
    final foto = FotoAgendamento(
      id: _uuid.v4(),
      agendamentoId: agendamentoId,
      tipo: tipo,
      url: url,
    );
    fotos.add(foto);
    if (!isDemo) {
      await Supabase.instance.client.from('fotos_agendamento').insert({
        'id': foto.id,
        'agendamento_id': agendamentoId,
        'tipo': tipo.name,
        'url': url,
      });
    }
    notifyListeners();
    return null;
  }

  String newId() => _uuid.v4();
}
