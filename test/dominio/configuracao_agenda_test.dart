import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/jornada.dart';
import 'package:agenda_nexo/dominio/modelos/limites_ocupacao.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regras da configuração da agenda; espelham a validação do banco
/// (`jornada_valida` e as constraints de `configuracoes_agenda`).
void main() {
  IntervaloJornada i(String inicio, String fim) => IntervaloJornada(
    IntervaloJornada.minutosDe(inicio),
    IntervaloJornada.minutosDe(fim, permitirFimDoDia: true),
  );

  group('IntervaloJornada', () {
    test('converte horários "HH:MM" e volta', () {
      expect(IntervaloJornada.minutosDe('08:30'), 510);
      expect(IntervaloJornada.horaDe(510), '08:30');
      expect(IntervaloJornada.minutosDe('24:00', permitirFimDoDia: true), 1440);
      expect(IntervaloJornada.horaDe(1440), '24:00');
    });

    test('recusa horários inválidos', () {
      for (final h in ['8:00', '25:00', '12:60', 'xx:yy']) {
        expect(() => IntervaloJornada.minutosDe(h), throwsFormatException);
      }
      expect(() => IntervaloJornada.minutosDe('24:00'), throwsFormatException);
    });
  });

  group('JornadaSemanal', () {
    test('padrão: segunda a sexta, 9 h por dia; fim de semana livre', () {
      final j = JornadaSemanal.padrao;
      expect(j.minutosNo(1), 9 * 60);
      expect(j.atendeNo(5), isTrue);
      expect(j.atendeNo(6), isFalse);
      expect(j.atendeNo(7), isFalse);
      expect(j.minutosNaSemana, 45 * 60);
      expect(j.validar(), isNull);
    });

    test('vários intervalos no dia e atendimento no fim de semana', () {
      final j = JornadaSemanal.padrao.comIntervalos(6, [
        i('09:00', '12:00'),
        i('14:00', '16:30'),
      ]);
      expect(j.minutosNo(6), 330);
      expect(j.validar(), isNull);
    });

    test('recusa as mesmas jornadas que o banco', () {
      String? erro(List<IntervaloJornada> intervalos) =>
          JornadaSemanal({1: intervalos}).validar();
      expect(erro([i('12:00', '08:00')]), contains('antes do fim'));
      expect(erro([i('08:00', '08:00')]), contains('antes do fim'));
      expect(
        erro([i('08:00', '12:00'), i('11:00', '13:00')]),
        contains('sobrepõem'),
      );
      expect(
        erro([i('13:00', '18:00'), i('08:00', '12:00')]),
        contains('fora de ordem'),
      );
      expect(
        erro([
          for (var h = 0; h < 7; h++) IntervaloJornada(h * 120, h * 120 + 60),
        ]),
        contains('no máximo'),
      );
    });

    test('mapa do banco: ida e volta, com dias sem atendimento', () {
      final mapa = {
        '1': [
          ['08:00', '12:00'],
          ['13:00', '18:00'],
        ],
        '7': [
          ['18:00', '24:00'],
        ],
      };
      final j = JornadaSemanal.deMapa(mapa);
      expect(j.minutosNo(1), 540);
      expect(j.minutosNo(7), 360);
      final volta = j.paraMapa();
      expect(volta.keys, ['1', '2', '3', '4', '5', '6', '7']);
      expect(volta['2'], isEmpty);
      expect(JornadaSemanal.deMapa(volta), j);
    });
  });

  group('LimitesOcupacao', () {
    const l = LimitesOcupacao.padrao; // 40 / 75 / 100

    test('valida ordem e faixa como o banco', () {
      expect(l.validar(), isNull);
      expect(
        const LimitesOcupacao(baixa: 80, moderada: 75, alta: 100).validar(),
        contains('crescentes'),
      );
      expect(
        const LimitesOcupacao(baixa: 0, moderada: 75, alta: 100).validar(),
        isNotNull,
      );
      expect(
        const LimitesOcupacao(baixa: 40, moderada: 75, alta: 101).validar(),
        isNotNull,
      );
    });
  });

  group('ConfiguracaoAgenda', () {
    final padrao = ConfiguracaoAgenda.padrao;

    test('padrão é válida e igual ao default do banco', () {
      expect(padrao.validar(), isNull);
      expect(padrao.fuso, 'America/Sao_Paulo');
      expect(padrao.feriadosIndisponiveis, isTrue);
      expect(padrao.limites, LimitesOcupacao.padrao);
    });

    test('valida UF, município e fuso', () {
      expect(padrao.copiarCom(uf: () => 'XX').validar(), 'UF inválida.');
      expect(padrao.copiarCom(uf: () => 'SP').validar(), isNull);
      expect(padrao.copiarCom(municipio: () => 'X').validar(), isNotNull);
      expect(padrao.copiarCom(fuso: 'Europe/Paris').validar(), isNotNull);
      expect(padrao.copiarCom(fuso: 'America/Manaus').validar(), isNull);
    });

    test('copiarCom permite limpar UF e município', () {
      final c = padrao.copiarCom(uf: () => 'SP', municipio: () => 'Santos');
      final limpa = c.copiarCom(uf: () => null, municipio: () => null);
      expect(limpa.uf, isNull);
      expect(limpa.municipio, isNull);
    });

    test('mapa do banco: ida e volta', () {
      final c = padrao.copiarCom(
        uf: () => 'SP',
        municipio: () => '  São Caetano do Sul ',
        limites: const LimitesOcupacao(baixa: 30, moderada: 60, alta: 90),
        feriadosIndisponiveis: false,
      );
      final mapa = c.paraMapa();
      expect(mapa['municipio'], 'São Caetano do Sul');
      expect(mapa['limite_baixa'], 30);
      final volta = ConfiguracaoAgenda.deMapa(mapa);
      expect(volta.uf, 'SP');
      expect(volta.feriadosIndisponiveis, isFalse);
      expect(volta.jornada, c.jornada);
    });
  });
}
