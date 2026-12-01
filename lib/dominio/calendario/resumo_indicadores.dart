import '../modelos/agendamento.dart';
import '../modelos/bloqueio_agenda.dart';
import '../modelos/configuracao_agenda.dart';
import '../modelos/feriado_personalizado.dart';
import '../modelos/indicadores_agenda.dart';
import 'feriados.dart';
import 'ocupacao.dart';

/// Ocupação de um dia do período.
typedef OcupacaoDoDia = ({DateTime dia, OcupacaoDia ocupacao});

/// Indicadores do período, calculados a partir dos totais do banco. A
/// ocupação usa a mesma regra da agenda ([CalculoOcupacao]).
class ResumoIndicadores {
  const ResumoIndicadores({
    required this.quantidades,
    required this.minutos,
    required this.dias,
    required this.porDiaSemana,
    required this.porHora,
    required this.pacientesAtendidos,
    required this.pacientesNovos,
  });

  /// Quantidade de atendimentos por situação.
  final Map<StatusAgendamento, int> quantidades;

  /// Minutos por situação.
  final Map<StatusAgendamento, int> minutos;

  /// Ocupação de cada dia do período, em ordem. Vazio sem a configuração.
  final List<OcupacaoDoDia> dias;

  /// Atendimentos não cancelados por dia da semana (1 = segunda).
  final Map<int, int> porDiaSemana;

  /// Atendimentos não cancelados por hora de início.
  final Map<int, int> porHora;

  final int pacientesAtendidos;
  final int pacientesNovos;

  int quantidade(StatusAgendamento s) => quantidades[s] ?? 0;

  /// Atendimentos que ocupam a agenda (todos menos os cancelados).
  int get naoCancelados => quantidades.entries
      .where((e) => e.key != StatusAgendamento.cancelado)
      .fold(0, (soma, e) => soma + e.value);

  int get total => naoCancelados + quantidade(StatusAgendamento.cancelado);

  /// Realizados ÷ (realizados + faltas), em %. `null` sem atendimentos
  /// concluídos.
  double? get taxaComparecimento {
    final base =
        quantidade(StatusAgendamento.realizado) +
        quantidade(StatusAgendamento.falta);
    return base == 0
        ? null
        : quantidade(StatusAgendamento.realizado) * 100 / base;
  }

  /// Cancelados ÷ total, em %.
  double? get taxaCancelamento =>
      total == 0 ? null : quantidade(StatusAgendamento.cancelado) * 100 / total;

  int get minutosRealizados => minutos[StatusAgendamento.realizado] ?? 0;

  int get minutosAgendados =>
      dias.fold(0, (soma, d) => soma + d.ocupacao.minutosAgendados);

  int get capacidadeMinutos =>
      dias.fold(0, (soma, d) => soma + d.ocupacao.capacidadeMinutos);

  /// Ocupação do período (soma dos minutos ÷ soma das capacidades), em %.
  double? get ocupacao => capacidadeMinutos == 0
      ? null
      : minutosAgendados * 100 / capacidadeMinutos;

  /// Hora de início com mais atendimentos (a mais cedo, em empate).
  int? get horarioMaisProcurado {
    if (porHora.isEmpty) return null;
    final ordenado = porHora.entries.toList()
      ..sort(
        (a, b) => b.value != a.value
            ? b.value.compareTo(a.value)
            : a.key.compareTo(b.key),
      );
    return ordenado.first.key;
  }

  static ResumoIndicadores calcular({
    required DateTime de,
    required DateTime ate,
    required IndicadoresAgenda indicadores,
    ConfiguracaoAgenda? configuracao,
    List<FeriadoPersonalizado> personalizados = const [],
    List<BloqueioAgenda> bloqueios = const [],
  }) {
    final quantidades = <StatusAgendamento, int>{};
    final minutos = <StatusAgendamento, int>{};
    final minutosPorDia = <DateTime, int>{};
    final porDiaSemana = <int, int>{};
    for (final t in indicadores.porDia) {
      quantidades.update(
        t.status,
        (v) => v + t.quantidade,
        ifAbsent: () => t.quantidade,
      );
      minutos.update(t.status, (v) => v + t.minutos, ifAbsent: () => t.minutos);
      if (t.status == StatusAgendamento.cancelado) continue;
      minutosPorDia.update(
        t.dia,
        (v) => v + t.minutos,
        ifAbsent: () => t.minutos,
      );
      porDiaSemana.update(
        t.dia.weekday,
        (v) => v + t.quantidade,
        ifAbsent: () => t.quantidade,
      );
    }

    final dias = <OcupacaoDoDia>[];
    if (configuracao != null) {
      final feriados = CalendarioFeriados.noPeriodo(de, ate, personalizados);
      for (
        var d = DateTime(de.year, de.month, de.day);
        !d.isAfter(ate);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        dias.add((
          dia: d,
          ocupacao: CalculoOcupacao.comMinutos(
            dia: d,
            configuracao: configuracao,
            feriados: feriados[d] ?? const [],
            bloqueios: [
              for (final b in bloqueios)
                if (b.trechoNoDia(d) != null) b,
            ],
            minutosAgendados: minutosPorDia[d] ?? 0,
          ),
        ));
      }
    }

    return ResumoIndicadores(
      quantidades: quantidades,
      minutos: minutos,
      dias: dias,
      porDiaSemana: porDiaSemana,
      porHora: indicadores.porHora,
      pacientesAtendidos: indicadores.pacientesAtendidos,
      pacientesNovos: indicadores.pacientesNovos,
    );
  }
}
