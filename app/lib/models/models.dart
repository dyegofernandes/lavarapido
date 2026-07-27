enum UserRole { admin, cliente }

enum AgendamentoStatus {
  agendado,
  emAndamento,
  pronto,
  entregue,
  cancelado,
}

extension AgendamentoStatusX on AgendamentoStatus {
  String get dbValue => switch (this) {
        AgendamentoStatus.agendado => 'agendado',
        AgendamentoStatus.emAndamento => 'em_andamento',
        AgendamentoStatus.pronto => 'pronto',
        AgendamentoStatus.entregue => 'entregue',
        AgendamentoStatus.cancelado => 'cancelado',
      };

  String get label => switch (this) {
        AgendamentoStatus.agendado => 'Agendado',
        AgendamentoStatus.emAndamento => 'Em andamento',
        AgendamentoStatus.pronto => 'Pronto',
        AgendamentoStatus.entregue => 'Entregue',
        AgendamentoStatus.cancelado => 'Cancelado',
      };

}

AgendamentoStatus agendamentoStatusFromDb(String v) => switch (v) {
      'em_andamento' => AgendamentoStatus.emAndamento,
      'pronto' => AgendamentoStatus.pronto,
      'entregue' => AgendamentoStatus.entregue,
      'cancelado' => AgendamentoStatus.cancelado,
      _ => AgendamentoStatus.agendado,
    };

enum FotoTipo { antes, depois, outro }

class Profile {
  Profile({
    required this.id,
    required this.role,
    required this.nome,
    this.telefone = '',
    this.email = '',
  });

  final String id;
  final UserRole role;
  final String nome;
  final String telefone;
  final String email;

  bool get isAdmin => role == UserRole.admin;
}

class EmpresaConfig {
  EmpresaConfig({
    required this.id,
    required this.nome,
    this.logoUrl,
    this.whatsapp,
    this.endereco,
    this.mensagemBoasVindas,
    this.horaAbertura = const Duration(hours: 8),
    this.horaFechamento = const Duration(hours: 18),
    this.slotMinutos = 60,
  });

  final String id;
  String nome;
  String? logoUrl;
  String? whatsapp;
  String? endereco;
  String? mensagemBoasVindas;
  Duration horaAbertura;
  Duration horaFechamento;
  int slotMinutos;

  EmpresaConfig copyWith({
    String? nome,
    String? logoUrl,
    String? whatsapp,
    String? endereco,
    String? mensagemBoasVindas,
    Duration? horaAbertura,
    Duration? horaFechamento,
    int? slotMinutos,
    bool clearLogo = false,
  }) {
    return EmpresaConfig(
      id: id,
      nome: nome ?? this.nome,
      logoUrl: clearLogo ? null : (logoUrl ?? this.logoUrl),
      whatsapp: whatsapp ?? this.whatsapp,
      endereco: endereco ?? this.endereco,
      mensagemBoasVindas: mensagemBoasVindas ?? this.mensagemBoasVindas,
      horaAbertura: horaAbertura ?? this.horaAbertura,
      horaFechamento: horaFechamento ?? this.horaFechamento,
      slotMinutos: slotMinutos ?? this.slotMinutos,
    );
  }
}

class Cliente {
  Cliente({
    required this.id,
    required this.nome,
    required this.telefone,
    required this.placa,
    required this.modelo,
    this.email,
    this.observacoes,
    this.userId,
  });

  final String id;
  String nome;
  String telefone;
  String placa;
  String modelo;
  String? email;
  String? observacoes;
  String? userId;
}

class Servico {
  Servico({
    required this.id,
    required this.nome,
    required this.duracaoMinutos,
    required this.preco,
    this.descricao,
    this.ativo = true,
  });

  final String id;
  String nome;
  String? descricao;
  int duracaoMinutos;
  double preco;
  bool ativo;
}

class FotoAgendamento {
  FotoAgendamento({
    required this.id,
    required this.agendamentoId,
    required this.tipo,
    required this.url,
  });

  final String id;
  final String agendamentoId;
  final FotoTipo tipo;
  final String url;
}

class BloqueioAgenda {
  BloqueioAgenda({
    required this.id,
    required this.inicio,
    required this.fim,
    this.motivo,
  });

  final String id;
  final DateTime inicio;
  final DateTime fim;
  final String? motivo;
}

class Agendamento {
  Agendamento({
    required this.id,
    required this.clienteId,
    required this.servicoId,
    required this.inicio,
    required this.fim,
    required this.status,
    this.criadoPor,
    this.observacoes,
    this.pagamentoStatus,
    this.pagoEm,
    this.pagarEm,
  });

  final String id;
  final String clienteId;
  final String servicoId;
  DateTime inicio;
  DateTime fim;
  AgendamentoStatus status;
  final String? criadoPor;
  String? observacoes;

  /// pago | a_prazo | pendente
  String? pagamentoStatus;
  DateTime? pagoEm;
  DateTime? pagarEm;

  bool get estaPago => pagamentoStatus == 'pago';
  bool get aPrazo => pagamentoStatus == 'a_prazo';
}

/// Horário liberado em uma data específica do calendário.
class Disponibilidade {
  Disponibilidade({
    required this.id,
    required this.data,
    required this.hora,
    this.ativo = true,
  });

  final String id;
  final DateTime data; // só ano/mês/dia
  final Duration hora;
  bool ativo;

  String get horaLabel {
    final h = hora.inHours.toString().padLeft(2, '0');
    final m = (hora.inMinutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  DateTime get dataOnly => DateTime(data.year, data.month, data.day);
}

const diasSemanaLabels = [
  'Domingo',
  'Segunda',
  'Terça',
  'Quarta',
  'Quinta',
  'Sexta',
  'Sábado',
];

enum NotificacaoTipo { status, promocao, lembrete, geral }

extension NotificacaoTipoX on NotificacaoTipo {
  String get dbValue => name;

  static NotificacaoTipo fromDb(String v) => switch (v) {
        'status' => NotificacaoTipo.status,
        'promocao' => NotificacaoTipo.promocao,
        'lembrete' => NotificacaoTipo.lembrete,
        _ => NotificacaoTipo.geral,
      };
}

class Notificacao {
  Notificacao({
    required this.id,
    required this.userId,
    required this.titulo,
    required this.corpo,
    required this.tipo,
    required this.createdAt,
    this.agendamentoId,
    this.lida = false,
  });

  final String id;
  final String userId;
  final String titulo;
  final String corpo;
  final NotificacaoTipo tipo;
  final String? agendamentoId;
  bool lida;
  final DateTime createdAt;
}

class RelatorioMensal {
  RelatorioMensal({
    required this.ano,
    required this.mes,
    required this.quantidade,
    required this.total,
    this.totalPago = 0,
    this.totalAReceber = 0,
  });

  final int ano;
  final int mes;
  final int quantidade;
  final double total;
  final double totalPago;
  final double totalAReceber;

  String get label {
    const nomes = [
      '',
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    return '${nomes[mes]} $ano';
  }
}
