import 'package:agenda_nexo/dominio/calendario/resumo_indicadores.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/indicadores_agenda.dart';
import 'package:flutter_test/flutter_test.dart';

TotalDiaSituacao _t(int dia, StatusAgendamento s, int qtd, int min) =>
    TotalDiaSituacao(
      dia: DateTime(2026, 12, dia),
      status: s,
      quantidade: qtd,
      minutos: min,
    );

void main() {
  // Dezembro/2026: 1º é terça; 25 é Natal (sexta).
  final de = DateTime(2026, 12);
  final ate = DateTime(2026, 12, 31);

  final indicadores = IndicadoresAgenda(
    porDia: [
      _t(1, StatusAgendamento.realizado, 3, 150),
      _t(1, StatusAgendamento.falta, 1, 50),
      _t(1, StatusAgendamento.cancelado, 2, 100),
      _t(2, StatusAgendamento.agendado, 4, 200),
      _t(25, StatusAgendamento.agendado, 1, 50), // atendimento no Natal
    ],
    porHora: const {9: 3, 10: 3, 14: 2},
    pacientesAtendidos: 2,
    pacientesNovos: 1,
  );

  test('converte a resposta do banco', () {
    final lido = IndicadoresAgenda.deMapa({
      'fuso': 'America/Sao_Paulo',
      'por_dia': [
        {
          'dia': '2026-12-01',
          'status': 'falta',
          'quantidade': 1,
          'minutos': 50,
        },
      ],
      'por_hora': [
        {'hora': 9, 'quantidade': 1},
      ],
      'pacientes_atendidos': 0,
      'pacientes_novos': 3,
    });
    expect(lido.porDia.single.dia, DateTime(2026, 12, 1));
    expect(lido.porDia.single.status, StatusAgendamento.falta);
    expect(lido.porHora, {9: 1});
    expect(lido.pacientesNovos, 3);
  });

  test('contagens, taxas e horas realizadas', () {
    final r = ResumoIndicadores.calcular(
      de: de,
      ate: ate,
      indicadores: indicadores,
    );
    expect(r.naoCancelados, 9);
    expect(r.total, 11);
    expect(r.quantidade(StatusAgendamento.realizado), 3);
    expect(r.taxaComparecimento, 75); // 3 de 4
    expect(r.taxaCancelamento, closeTo(18.2, 0.1)); // 2 de 11
    expect(r.minutosRealizados, 150);
    expect(r.porDiaSemana, {2: 4, 3: 4, 5: 1}); // ter, qua, sex
    expect(r.horarioMaisProcurado, 9); // empate 9/10 → mais cedo
    expect(r.pacientesAtendidos, 2);
    // Sem configuração não há ocupação.
    expect(r.dias, isEmpty);
    expect(r.ocupacao, isNull);
  });

  test('ocupação do período com jornada, feriado e bloqueio', () {
    final r = ResumoIndicadores.calcular(
      de: de,
      ate: ate,
      indicadores: indicadores,
      configuracao: ConfiguracaoAgenda.padrao,
      bloqueios: [
        BloqueioAgenda(
          id: 'b',
          inicio: DateTime(2026, 12, 2, 8),
          fim: DateTime(2026, 12, 2, 12),
        ),
      ],
    );
    expect(r.dias, hasLength(31));
    final dia1 = r.dias.first.ocupacao;
    expect((dia1.minutosAgendados, dia1.capacidadeMinutos), (200, 540));
    final dia2 = r.dias[1].ocupacao;
    expect((dia2.minutosAgendados, dia2.capacidadeMinutos), (200, 300));
    final natal = r.dias[24].ocupacao;
    expect(natal.capacidadeMinutos, 0);
    expect(natal.minutosAgendados, 50);

    // Dias úteis de dez/2026: 23, menos o Natal = 22 → 22 × 540 − 240.
    expect(r.capacidadeMinutos, 22 * 540 - 240);
    expect(r.minutosAgendados, 450);
    expect(r.ocupacao, closeTo(450 * 100 / (22 * 540 - 240), 0.001));
  });

  test('período vazio', () {
    final r = ResumoIndicadores.calcular(
      de: de,
      ate: ate,
      indicadores: IndicadoresAgenda.vazio,
      configuracao: ConfiguracaoAgenda.padrao,
    );
    expect(r.total, 0);
    expect(r.taxaComparecimento, isNull);
    expect(r.taxaCancelamento, isNull);
    expect(r.horarioMaisProcurado, isNull);
    expect(r.ocupacao, 0);
  });
}
