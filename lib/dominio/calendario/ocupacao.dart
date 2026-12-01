import '../modelos/agendamento.dart';
import '../modelos/bloqueio_agenda.dart';
import '../modelos/configuracao_agenda.dart';
import '../modelos/limites_ocupacao.dart';
import 'feriados.dart';

/// Por que o dia não tem capacidade de atendimento.
enum MotivoSemCapacidade {
  foraDaJornada('Dia sem horário de atendimento'),
  feriado('Feriado sem atendimento'),
  bloqueado('Dia bloqueado');

  const MotivoSemCapacidade(this.rotulo);
  final String rotulo;
}

/// Ocupação de um dia: minutos agendados ÷ capacidade da jornada.
class OcupacaoDia {
  const OcupacaoDia({
    required this.minutosAgendados,
    required this.capacidadeMinutos,
    this.motivoSemCapacidade,
  });

  /// Soma da duração dos atendimentos não cancelados do dia.
  final int minutosAgendados;

  /// Minutos da jornada do dia, descontados bloqueios e (se configurado)
  /// feriados.
  final int capacidadeMinutos;

  /// Preenchido quando a capacidade é zero.
  final MotivoSemCapacidade? motivoSemCapacidade;

  /// Percentual (pode passar de 100); `null` sem capacidade.
  double? get percentual => capacidadeMinutos == 0
      ? null
      : minutosAgendados * 100 / capacidadeMinutos;

  /// Faixa de cor. Sem capacidade: lotada se houver atendimentos (estão
  /// fora da jornada), senão `null` (dia sem atendimento).
  NivelOcupacao? nivel(LimitesOcupacao limites) {
    final p = percentual;
    if (p == null) return minutosAgendados > 0 ? NivelOcupacao.lotada : null;
    return limites.nivelPara(p);
  }

  @override
  bool operator ==(Object other) =>
      other is OcupacaoDia &&
      other.minutosAgendados == minutosAgendados &&
      other.capacidadeMinutos == capacidadeMinutos &&
      other.motivoSemCapacidade == motivoSemCapacidade;

  @override
  int get hashCode =>
      Object.hash(minutosAgendados, capacidadeMinutos, motivoSemCapacidade);

  @override
  String toString() =>
      'OcupacaoDia($minutosAgendados/$capacidadeMinutos, $motivoSemCapacidade)';
}

/// Cálculo da ocupação (regras definidas pelo usuário):
///  * capacidade = jornada do dia da semana − bloqueios; zero em feriado
///    (exceto ponto facultativo) se `feriadosIndisponiveis`;
///  * minutos agendados = atendimentos não cancelados que começam no dia.
abstract final class CalculoOcupacao {
  static int _minutos(DateTime dia, DateTime d) =>
      d.difference(DateTime(dia.year, dia.month, dia.day)).inMinutes;

  /// Capacidade do [dia] em minutos e, se zero, o motivo.
  static (int, MotivoSemCapacidade?) capacidade({
    required DateTime dia,
    required ConfiguracaoAgenda configuracao,
    required List<Feriado> feriados,
    required List<BloqueioAgenda> bloqueios,
  }) {
    final intervalos = configuracao.jornada.intervalosDo(dia.weekday);
    if (intervalos.isEmpty) return (0, MotivoSemCapacidade.foraDaJornada);
    if (configuracao.feriadosIndisponiveis &&
        feriados.any((f) => f.diaIndisponivel)) {
      return (0, MotivoSemCapacidade.feriado);
    }
    // Trechos bloqueados no dia, em minutos desde a meia-noite. Bloqueios
    // não se sobrepõem (regra do banco) e os intervalos da jornada também
    // não; então basta somar as interseções.
    final trechos = [
      for (final b in bloqueios)
        if (b.trechoNoDia(dia) case final t?)
          (_minutos(dia, t.inicio), _minutos(dia, t.fim)),
    ];
    var total = 0;
    for (final i in intervalos) {
      var livre = i.duracao;
      for (final (ini, fim) in trechos) {
        final sobra =
            (fim < i.fim ? fim : i.fim) - (ini > i.inicio ? ini : i.inicio);
        if (sobra > 0) livre -= sobra;
      }
      total += livre;
    }
    return (total, total == 0 ? MotivoSemCapacidade.bloqueado : null);
  }

  /// Ocupação do [dia]. [agendamentos] são os que começam no dia.
  static OcupacaoDia doDia({
    required DateTime dia,
    required ConfiguracaoAgenda configuracao,
    required List<Feriado> feriados,
    required List<BloqueioAgenda> bloqueios,
    required List<Agendamento> agendamentos,
  }) => comMinutos(
    dia: dia,
    configuracao: configuracao,
    feriados: feriados,
    bloqueios: bloqueios,
    minutosAgendados: agendamentos
        .where((a) => a.status != StatusAgendamento.cancelado)
        .fold(0, (soma, a) => soma + a.duracao.inMinutes),
  );

  /// Ocupação do [dia] a partir dos minutos já somados (indicadores, que
  /// recebem os totais agregados pelo banco).
  static OcupacaoDia comMinutos({
    required DateTime dia,
    required ConfiguracaoAgenda configuracao,
    required List<Feriado> feriados,
    required List<BloqueioAgenda> bloqueios,
    required int minutosAgendados,
  }) {
    final (capacidade, motivo) = CalculoOcupacao.capacidade(
      dia: dia,
      configuracao: configuracao,
      feriados: feriados,
      bloqueios: bloqueios,
    );
    return OcupacaoDia(
      minutosAgendados: minutosAgendados,
      capacidadeMinutos: capacidade,
      motivoSemCapacidade: motivo,
    );
  }
}
