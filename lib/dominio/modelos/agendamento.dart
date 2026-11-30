import 'paciente.dart';

/// Situação do atendimento (enum `agendamento_status` no banco).
enum StatusAgendamento {
  agendado('Agendado'),
  realizado('Realizado'),
  cancelado('Cancelado'),
  falta('Falta');

  const StatusAgendamento(this.rotulo);
  final String rotulo;

  static StatusAgendamento deBanco(String valor) =>
      values.firstWhere((s) => s.name == valor);
}

/// Situação da cópia do agendamento no Google Calendar (enum `sinc_status`).
enum StatusSincronizacao {
  pendente,
  sincronizado,
  erro,

  /// Google Calendar não conectado: nada a sincronizar.
  desativada;

  static StatusSincronizacao deBanco(String valor) =>
      values.firstWhere((s) => s.name == valor);
}

/// Atendimento de um paciente. Horários vêm do banco em UTC e são
/// convertidos para o fuso do aparelho.
class Agendamento {
  const Agendamento({
    required this.id,
    required this.pacienteId,
    required this.inicio,
    required this.fim,
    this.paciente,
    this.status = StatusAgendamento.agendado,
    this.sincStatus = StatusSincronizacao.desativada,
    this.sincVersao = 0,
  });

  final String id;
  final String pacienteId;

  /// Dados do paciente para exibição (vêm junto na consulta).
  final Paciente? paciente;
  final DateTime inicio;
  final DateTime fim;
  final StatusAgendamento status;
  final StatusSincronizacao sincStatus;

  /// Última versão enviada ao Google (0 = nunca enviado).
  final int sincVersao;

  Duration get duracao => fim.difference(inicio);

  /// Já existe (ou pode existir) um evento no Google que precisa ser
  /// removido antes da exclusão definitiva.
  bool get possuiEventoGoogle =>
      sincVersao > 0 || sincStatus != StatusSincronizacao.desativada;

  /// Colunas lidas do banco, com o paciente embutido (via FK composta).
  static const colunas =
      'id, paciente_id, inicio, fim, status, sinc_status, sinc_versao, '
      'paciente:pacientes(${Paciente.colunas})';

  factory Agendamento.deMapa(Map<String, dynamic> mapa) {
    final paciente = mapa['paciente'];
    return Agendamento(
      id: mapa['id'] as String,
      pacienteId: mapa['paciente_id'] as String,
      paciente: paciente == null
          ? null
          : Paciente.deMapa(paciente as Map<String, dynamic>),
      inicio: DateTime.parse(mapa['inicio'] as String).toLocal(),
      fim: DateTime.parse(mapa['fim'] as String).toLocal(),
      status: StatusAgendamento.deBanco(mapa['status'] as String),
      sincStatus: StatusSincronizacao.deBanco(mapa['sinc_status'] as String),
      sincVersao: mapa['sinc_versao'] as int,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Agendamento &&
      other.id == id &&
      other.pacienteId == pacienteId &&
      other.inicio == inicio &&
      other.fim == fim &&
      other.status == status &&
      other.sincStatus == sincStatus;

  @override
  int get hashCode => Object.hash(id, pacienteId, inicio, fim, status);
}

/// Dados editáveis de um agendamento, no formato do banco.
class DadosAgendamento {
  const DadosAgendamento({
    required this.pacienteId,
    required this.inicio,
    required this.fim,
    this.status = StatusAgendamento.agendado,
  });

  final String pacienteId;
  final DateTime inicio;
  final DateTime fim;
  final StatusAgendamento status;

  Map<String, dynamic> paraMapa() => {
    'paciente_id': pacienteId,
    'inicio': inicio.toUtc().toIso8601String(),
    'fim': fim.toUtc().toIso8601String(),
    'status': status.name,
  };
}
