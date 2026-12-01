import 'package:agenda_nexo/apresentacao/indicadores/controladores/controlador_indicadores.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/indicadores_agenda.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_bloqueios_falso.dart';
import '../falsos/repositorio_configuracao_agenda_falso.dart';
import '../falsos/repositorio_feriados_falso.dart';
import '../falsos/repositorio_indicadores_falso.dart';

const _semConexao = ErroAplicativo(TipoErro.semConexao, 'Sem conexão.');

void main() {
  late RepositorioIndicadoresFalso indicadores;
  late RepositorioConfiguracaoAgendaFalso configuracao;
  late RepositorioFeriadosFalso feriados;
  late RepositorioBloqueiosFalso bloqueios;
  late ControladorIndicadores controlador;

  setUp(() {
    indicadores = RepositorioIndicadoresFalso(
      IndicadoresAgenda(
        porDia: [
          TotalDiaSituacao(
            dia: DateTime(2026, 12, 1),
            status: StatusAgendamento.realizado,
            quantidade: 2,
            minutos: 100,
          ),
          TotalDiaSituacao(
            dia: DateTime(2027, 1, 5),
            status: StatusAgendamento.agendado,
            quantidade: 1,
            minutos: 50,
          ),
        ],
        porHora: const {9: 2},
        pacientesAtendidos: 1,
        pacientesNovos: 0,
      ),
    );
    configuracao = RepositorioConfiguracaoAgendaFalso();
    feriados = RepositorioFeriadosFalso();
    bloqueios = RepositorioBloqueiosFalso();
    controlador = ControladorIndicadores(
      indicadores: indicadores,
      configuracao: configuracao,
      feriados: feriados,
      bloqueios: bloqueios,
      agora: () => DateTime(2026, 12, 15, 10),
    );
  });

  test('carrega o mês atual, do dia 1 ao último dia', () async {
    await controlador.carregar();
    expect(controlador.de, DateTime(2026, 12));
    expect(controlador.ate, DateTime(2026, 12, 31));
    expect(indicadores.chamadas, ['buscar:2026-12-01:2026-12-31']);
    final r = controlador.resumo!;
    expect(r.quantidade(StatusAgendamento.realizado), 2);
    expect(r.dias, hasLength(31));
    expect(controlador.limites, isNotNull);
    expect(controlador.ocupacaoIndisponivel, isFalse);
    expect(controlador.ocupacaoAproximada, isFalse);
  });

  test('troca de mês', () async {
    await controlador.carregar();
    final carregando = controlador.mudarMes(1);
    // Durante a carga do novo mês, os números do anterior somem.
    expect(controlador.resumo, isNull);
    await carregando;
    expect(controlador.mes, DateTime(2027));
    expect(controlador.ate, DateTime(2027, 1, 31));
    expect(controlador.resumo!.quantidade(StatusAgendamento.agendado), 1);
    await controlador.mudarMes(-2);
    expect(controlador.mes, DateTime(2026, 11));
    expect(controlador.ate, DateTime(2026, 11, 30));
  });

  test('erro nos indicadores é exibido com "tentar novamente"', () async {
    indicadores.proximoErro = _semConexao;
    await controlador.carregar();
    expect(controlador.erro?.tipo, TipoErro.semConexao);
    expect(controlador.resumo, isNull);
    await controlador.carregar();
    expect(controlador.erro, isNull);
    expect(controlador.resumo, isNotNull);
  });

  test('sem configuração: indicadores sem ocupação', () async {
    configuracao.proximoErro = _semConexao;
    await controlador.carregar();
    expect(controlador.resumo!.total, 2);
    expect(controlador.resumo!.dias, isEmpty);
    expect(controlador.ocupacaoIndisponivel, isTrue);
  });

  test('sem feriados ou bloqueios: ocupação aproximada', () async {
    bloqueios.proximoErro = _semConexao;
    await controlador.carregar();
    expect(controlador.ocupacaoAproximada, isTrue);
    expect(controlador.resumo!.dias, hasLength(31));
  });
}
