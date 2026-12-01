import 'package:agenda_nexo/apresentacao/configuracoes/controladores/controlador_configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/jornada.dart';
import 'package:agenda_nexo/dominio/modelos/limites_ocupacao.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_configuracao_agenda_falso.dart';

void main() {
  late RepositorioConfiguracaoAgendaFalso repositorio;
  late ControladorConfiguracaoAgenda controlador;

  setUp(() async {
    repositorio = RepositorioConfiguracaoAgendaFalso();
    controlador = ControladorConfiguracaoAgenda(repositorio);
    await controlador.carregar();
  });

  test('sem configuração salva, começa pela padrão e sem alterações', () {
    expect(controlador.carregou, isTrue);
    expect(controlador.configuracao, ConfiguracaoAgenda.padrao);
    expect(controlador.alterado, isFalse);
  });

  test('erro de carga fica disponível para "tentar novamente"', () async {
    final outro = RepositorioConfiguracaoAgendaFalso()
      ..proximoErro = const ErroAplicativo(TipoErro.semConexao, 'Sem conexão.');
    final c = ControladorConfiguracaoAgenda(outro);
    await c.carregar();
    expect(c.carregou, isFalse);
    expect(c.erroCarga?.tipo, TipoErro.semConexao);
    await c.carregar();
    expect(c.carregou, isTrue);
  });

  test('liga o sábado com um intervalo e desliga a segunda', () {
    controlador.definirAtendimento(6, atende: true);
    controlador.definirAtendimento(1, atende: false);
    final j = controlador.configuracao.jornada;
    expect(j.intervalosDo(6), [const IntervaloJornada(480, 720)]);
    expect(j.atendeNo(1), isFalse);
    expect(controlador.alterado, isTrue);
  });

  test('adiciona intervalo após o último e respeita o limite', () {
    // Terça: 08–12 e 13–18 → próximo começa às 18:00.
    expect(controlador.adicionarIntervalo(2), isTrue);
    expect(
      controlador.configuracao.jornada.intervalosDo(2).last,
      const IntervaloJornada(1080, 1140),
    );
    while (controlador.adicionarIntervalo(2)) {}
    expect(
      controlador.configuracao.jornada.intervalosDo(2),
      hasLength(JornadaSemanal.maximoIntervalosPorDia),
    );
  });

  test('editar mantém os intervalos em ordem; remover funciona', () {
    // Move o intervalo da tarde (índice 1) para antes do da manhã.
    controlador.alterarIntervalo(3, 1, const IntervaloJornada(360, 420));
    final terca = controlador.configuracao.jornada.intervalosDo(3);
    expect(terca.first, const IntervaloJornada(360, 420));
    controlador.removerIntervalo(3, 0);
    expect(controlador.configuracao.jornada.intervalosDo(3), hasLength(1));
  });

  test('repetir nos dias úteis copia os horários do dia', () {
    controlador.alterarIntervalo(1, 0, const IntervaloJornada(540, 720));
    controlador.repetirNosDiasUteis(1);
    final j = controlador.configuracao.jornada;
    for (final d in [2, 3, 4, 5]) {
      expect(j.intervalosDo(d), j.intervalosDo(1));
    }
    expect(j.atendeNo(6), isFalse, reason: 'fim de semana não é alterado');
  });

  test('jornada inválida não é enviada ao banco', () async {
    controlador.alterarIntervalo(1, 0, const IntervaloJornada(800, 700));
    expect(controlador.erroValidacao, contains('antes do fim'));
    final r = await controlador.salvar();
    expect(r, isA<Falha<ConfiguracaoAgenda>>());
    expect(repositorio.chamadas, ['buscar']);
  });

  test('corrigir um campo apaga o erro exibido', () async {
    repositorio.proximoErro = const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão.',
    );
    controlador.definirUf('SP');
    await controlador.salvar();
    expect(controlador.erro, isNotNull);
    controlador.definirMunicipio('Santos');
    expect(controlador.erro, isNull);
  });

  test(
    'salva localidade, limites e feriados; depois não há alterações',
    () async {
      controlador
        ..definirUf('SP')
        ..definirMunicipio('São Caetano do Sul')
        ..definirFuso('America/Manaus')
        ..definirFeriadosIndisponiveis(false)
        ..definirLimites(
          const LimitesOcupacao(baixa: 30, moderada: 60, alta: 90),
        );
      final r = await controlador.salvar();
      expect(r, isA<Sucesso<ConfiguracaoAgenda>>());
      expect(repositorio.salva?.uf, 'SP');
      expect(repositorio.salva?.limites.alta, 90);
      expect(controlador.alterado, isFalse);
    },
  );

  test('município vazio vira nulo', () {
    controlador.definirMunicipio('   ');
    expect(controlador.configuracao.municipio, isNull);
  });
}
