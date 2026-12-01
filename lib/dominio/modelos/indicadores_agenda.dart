import 'agendamento.dart';

/// Totais de um dia e situação, agregados pelo banco.
class TotalDiaSituacao {
  const TotalDiaSituacao({
    required this.dia,
    required this.status,
    required this.quantidade,
    required this.minutos,
  });

  /// Data local (fuso da configuração), sem horário.
  final DateTime dia;
  final StatusAgendamento status;
  final int quantidade;
  final int minutos;

  factory TotalDiaSituacao.deMapa(Map<String, dynamic> mapa) =>
      TotalDiaSituacao(
        dia: DateTime.parse(mapa['dia'] as String),
        status: StatusAgendamento.deBanco(mapa['status'] as String),
        quantidade: mapa['quantidade'] as int,
        minutos: mapa['minutos'] as int,
      );
}

/// Resposta da função `indicadores_agenda(de, ate)`: só números, nenhum
/// dado de paciente.
class IndicadoresAgenda {
  const IndicadoresAgenda({
    required this.porDia,
    required this.porHora,
    required this.pacientesAtendidos,
    required this.pacientesNovos,
  });

  final List<TotalDiaSituacao> porDia;

  /// Atendimentos não cancelados por hora de início (0–23).
  final Map<int, int> porHora;

  /// Pacientes distintos com atendimento realizado no período.
  final int pacientesAtendidos;

  /// Pacientes cadastrados no período.
  final int pacientesNovos;

  static const vazio = IndicadoresAgenda(
    porDia: [],
    porHora: {},
    pacientesAtendidos: 0,
    pacientesNovos: 0,
  );

  factory IndicadoresAgenda.deMapa(Map<String, dynamic> mapa) =>
      IndicadoresAgenda(
        porDia: [
          for (final linha in mapa['por_dia'] as List<dynamic>)
            TotalDiaSituacao.deMapa(linha as Map<String, dynamic>),
        ],
        porHora: {
          for (final linha in mapa['por_hora'] as List<dynamic>)
            (linha as Map<String, dynamic>)['hora'] as int:
                linha['quantidade'] as int,
        },
        pacientesAtendidos: mapa['pacientes_atendidos'] as int,
        pacientesNovos: mapa['pacientes_novos'] as int,
      );
}
