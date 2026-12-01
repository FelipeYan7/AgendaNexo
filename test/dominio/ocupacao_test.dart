import 'package:agenda_nexo/dominio/calendario/feriados.dart';
import 'package:agenda_nexo/dominio/calendario/ocupacao.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/limites_ocupacao.dart';
import 'package:flutter_test/flutter_test.dart';

/// Terça-feira, 08/12/2026. Jornada padrão: 08–12 e 13–18 (540 min).
final _terca = DateTime(2026, 12, 8);
DateTime _as(int hora, [int minuto = 0]) =>
    DateTime(_terca.year, _terca.month, _terca.day, hora, minuto);

Agendamento _atendimento(
  String id,
  DateTime inicio,
  int minutos, {
  StatusAgendamento status = StatusAgendamento.agendado,
}) => Agendamento(
  id: id,
  pacienteId: 'p1',
  inicio: inicio,
  fim: inicio.add(Duration(minutes: minutos)),
  status: status,
);

BloqueioAgenda _bloqueio(DateTime inicio, DateTime fim) =>
    BloqueioAgenda(id: 'b', inicio: inicio, fim: fim);

(int, MotivoSemCapacidade?) _capacidade({
  DateTime? dia,
  ConfiguracaoAgenda? configuracao,
  List<Feriado> feriados = const [],
  List<BloqueioAgenda> bloqueios = const [],
}) => CalculoOcupacao.capacidade(
  dia: dia ?? _terca,
  configuracao: configuracao ?? ConfiguracaoAgenda.padrao,
  feriados: feriados,
  bloqueios: bloqueios,
);

void main() {
  group('faixas (limites padrão 40/75/100)', () {
    const l = LimitesOcupacao.padrao;
    test('abaixo do limite é a faixa anterior; no limite, a seguinte', () {
      expect(l.nivelPara(0), NivelOcupacao.baixa);
      expect(l.nivelPara(39.4), NivelOcupacao.baixa);
      expect(l.nivelPara(40), NivelOcupacao.moderada);
      expect(l.nivelPara(74.4), NivelOcupacao.moderada);
      expect(l.nivelPara(75), NivelOcupacao.alta);
      expect(l.nivelPara(99.4), NivelOcupacao.alta);
      expect(l.nivelPara(100), NivelOcupacao.lotada);
    });
    test('a faixa segue o percentual exibido (arredondado)', () {
      const l = LimitesOcupacao.padrao;
      // 39,8% aparece como "40%": faixa moderada, não baixa.
      expect(l.nivelPara(39.8), NivelOcupacao.moderada);
      expect(l.nivelPara(99.6), NivelOcupacao.lotada);
      expect(l.nivelPara(100), NivelOcupacao.lotada);
      expect(l.nivelPara(150), NivelOcupacao.lotada);
    });
    test('limites configurados', () {
      const outro = LimitesOcupacao(baixa: 20, moderada: 50, alta: 80);
      expect(outro.nivelPara(30), NivelOcupacao.moderada);
      expect(outro.nivelPara(80), NivelOcupacao.lotada);
    });
  });

  group('capacidade', () {
    test('jornada do dia da semana', () {
      expect(_capacidade(), (540, null));
      expect(_capacidade(dia: DateTime(2026, 12, 12)), (
        0,
        MotivoSemCapacidade.foraDaJornada,
      )); // sábado
    });

    test('feriado indisponível zera; facultativo não; regra desligada', () {
      final natal = CalendarioFeriados.nacionais(2026)
          .firstWhere((f) => f.nome == 'Natal');
      final carnaval = CalendarioFeriados.nacionais(2026)
          .firstWhere((f) => f.tipo == TipoFeriado.facultativo);
      expect(_capacidade(feriados: [natal]), (0, MotivoSemCapacidade.feriado));
      expect(_capacidade(feriados: [carnaval]), (540, null));
      expect(
        _capacidade(
          feriados: [natal],
          configuracao: ConfiguracaoAgenda.padrao.copiarCom(
            feriadosIndisponiveis: false,
          ),
        ),
        (540, null),
      );
    });

    test('desconta bloqueios, inclusive os que cruzam o almoço', () {
      expect(_capacidade(bloqueios: [_bloqueio(_as(8), _as(10))]), (420, null));
      // 11–14: 60 min da manhã + 60 min da tarde; o almoço não conta.
      expect(_capacidade(bloqueios: [_bloqueio(_as(11), _as(14))]), (
        420,
        null,
      ));
      // Bloqueio que começou no dia anterior e vai até 09:30.
      expect(
        _capacidade(
          bloqueios: [_bloqueio(DateTime(2026, 12, 7, 20), _as(9, 30))],
        ),
        (450, null),
      );
      expect(
        _capacidade(bloqueios: [_bloqueio(_terca, DateTime(2026, 12, 9))]),
        (0, MotivoSemCapacidade.bloqueado),
      );
    });
  });

  group('ocupação do dia', () {
    OcupacaoDia ocupacao(
      List<Agendamento> agendamentos, {
      List<BloqueioAgenda> bloqueios = const [],
      DateTime? dia,
    }) => CalculoOcupacao.doDia(
      dia: dia ?? _terca,
      configuracao: ConfiguracaoAgenda.padrao,
      feriados: const [],
      bloqueios: bloqueios,
      agendamentos: agendamentos,
    );

    test('minutos agendados ÷ capacidade, sem os cancelados', () {
      final o = ocupacao([
        _atendimento('a', _as(8), 50),
        _atendimento('b', _as(9), 50),
        _atendimento('c', _as(10), 50, status: StatusAgendamento.cancelado),
        _atendimento('d', _as(14), 60, status: StatusAgendamento.realizado),
        _atendimento('e', _as(15), 60, status: StatusAgendamento.falta),
      ]);
      expect(o.minutosAgendados, 220);
      expect(o.capacidadeMinutos, 540);
      expect(o.percentual, closeTo(40.74, 0.01));
      expect(o.nivel(LimitesOcupacao.padrao), NivelOcupacao.moderada);
    });

    test('dia vazio fica na faixa baixa (0%)', () {
      final o = ocupacao(const []);
      expect(o.percentual, 0);
      expect(o.nivel(LimitesOcupacao.padrao), NivelOcupacao.baixa);
    });

    test('bloqueio reduz a capacidade e aumenta a ocupação', () {
      final atendimentos = [
        _atendimento('a', _as(14), 60),
        _atendimento('b', _as(15), 60),
      ];
      expect(ocupacao(atendimentos).percentual, closeTo(22.2, 0.1));
      final comBloqueio = ocupacao(
        atendimentos,
        bloqueios: [_bloqueio(_as(8), _as(12))],
      );
      expect(comBloqueio.capacidadeMinutos, 300);
      expect(comBloqueio.percentual, 40);
      expect(comBloqueio.nivel(LimitesOcupacao.padrao), NivelOcupacao.moderada);
    });

    test('acima da capacidade é lotada', () {
      final o = ocupacao([
        for (var h = 8; h < 12; h++) _atendimento('m$h', _as(h), 60),
        for (var h = 13; h < 19; h++) _atendimento('t$h', _as(h), 60),
      ]);
      expect(o.percentual, closeTo(111.1, 0.1));
      expect(o.nivel(LimitesOcupacao.padrao), NivelOcupacao.lotada);
    });

    test('sem capacidade: sem faixa, ou lotada se houver atendimentos', () {
      final sabado = DateTime(2026, 12, 12);
      final vazio = ocupacao(const [], dia: sabado);
      expect(vazio.percentual, isNull);
      expect(vazio.nivel(LimitesOcupacao.padrao), isNull);
      expect(vazio.motivoSemCapacidade, MotivoSemCapacidade.foraDaJornada);

      final comAtendimento = ocupacao([
        _atendimento('s', DateTime(2026, 12, 12, 9), 50),
      ], dia: sabado);
      expect(comAtendimento.minutosAgendados, 50);
      expect(
        comAtendimento.nivel(LimitesOcupacao.padrao),
        NivelOcupacao.lotada,
      );
    });
  });
}
