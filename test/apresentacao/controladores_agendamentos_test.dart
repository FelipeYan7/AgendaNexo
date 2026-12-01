import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dominio/calendario/feriados.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/limites_ocupacao.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/apresentacao/agendamentos/controladores/controlador_agenda.dart';
import 'package:agenda_nexo/apresentacao/agendamentos/controladores/controlador_formulario_agendamento.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_agendamento_falso.dart';
import '../falsos/repositorio_bloqueios_falso.dart';
import '../falsos/repositorio_configuracao_agenda_falso.dart';
import '../falsos/repositorio_feriados_falso.dart';
import '../falsos/repositorio_paciente_falso.dart';

/// "Agora" fixo para os testes: segunda-feira, 30/11/2026, 10:00.
final _agora = DateTime(2026, 11, 30, 10);
DateTime _relogio() => _agora;

const _ana = Paciente(id: 'p1', nome: 'Ana Exemplo', telefone: '2133334444');
const _bia = Paciente(
  id: 'p2',
  nome: 'Bia Inativa',
  telefone: '1133334444',
  ativo: false,
);

Agendamento _agendamento(
  String id,
  DateTime inicio, {
  int minutos = 50,
  StatusAgendamento status = StatusAgendamento.agendado,
  Paciente paciente = _ana,
}) => Agendamento(
  id: id,
  pacienteId: paciente.id,
  paciente: paciente,
  inicio: inicio,
  fim: inicio.add(Duration(minutes: minutos)),
  status: status,
);

void main() {
  group('ControladorFormularioAgendamento', () {
    late RepositorioAgendamentoFalso agendamentos;
    late RepositorioPacienteFalso pacientes;
    late RepositorioFeriadosFalso feriados;
    late RepositorioBloqueiosFalso bloqueios;

    setUp(() {
      bloqueios = RepositorioBloqueiosFalso();
      feriados = RepositorioFeriadosFalso(const [
        FeriadoPersonalizado(
          id: 'f1',
          nome: 'Folga',
          abrangencia: AbrangenciaFeriado.pessoal,
          dia: 4,
          mes: 12,
        ),
      ]);
      pacientes = RepositorioPacienteFalso([_ana, _bia]);
      agendamentos = RepositorioAgendamentoFalso(
        pacientes: [_ana, _bia],
        agora: _relogio,
      );
    });

    ControladorFormularioAgendamento novo({DateTime? dia}) =>
        ControladorFormularioAgendamento(
          agendamentos,
          pacientes,
          feriados: feriados,
          bloqueios: bloqueios,
          diaInicial: dia,
          agora: _relogio,
        );

    test('oferece só pacientes ativos e começa no dia indicado', () async {
      final controlador = novo(dia: DateTime(2026, 12, 3, 15));
      await controlador.carregar();
      expect(controlador.pacientesDisponiveis, [_ana]);
      expect(controlador.data, DateTime(2026, 12, 3));
      expect(controlador.duracaoMinutos, 50);
    });

    test('valida campos obrigatórios e RN02 antes de enviar', () async {
      final controlador = novo();
      await controlador.carregar();
      expect(controlador.validar(), 'Escolha o paciente.');

      controlador.escolherPaciente(_ana);
      expect(controlador.validar(), 'Escolha o horário.');

      controlador.escolherHorario((hora: 9, minuto: 0)); // hoje, 9h: já passou
      final r = await controlador.salvar();
      expect((r as Falha).erro.mensagem, contains('futuros'));
      expect(controlador.erro, isNotNull);
      expect(agendamentos.chamadas, isEmpty);
    });

    test('corrigir um campo apaga o erro anterior', () async {
      final controlador = novo();
      await controlador.carregar();
      await controlador.salvar();
      expect(controlador.erro?.mensagem, 'Escolha o paciente.');
      controlador.escolherPaciente(_ana);
      expect(controlador.erro, isNull);
    });

    test('cria com término calculado pela duração', () async {
      final controlador = novo(dia: DateTime(2026, 12, 1));
      await controlador.carregar();
      controlador
        ..escolherPaciente(_ana)
        ..escolherHorario((hora: 14, minuto: 30))
        ..escolherDuracao(60);
      final r = await controlador.salvar();
      final a = (r as Sucesso<Agendamento>).valor;
      expect(a.inicio, DateTime(2026, 12, 1, 14, 30));
      expect(a.fim, DateTime(2026, 12, 1, 15, 30));
    });

    test('RN03: horário sobreposto é recusado com mensagem clara', () async {
      agendamentos.agendamentos.add(
        _agendamento('x', DateTime(2026, 12, 1, 14)),
      );
      final controlador = novo(dia: DateTime(2026, 12, 1));
      await controlador.carregar();
      controlador
        ..escolherPaciente(_ana)
        ..escolherHorario((hora: 14, minuto: 30));
      final r = await controlador.salvar();
      expect((r as Falha).erro.mensagem, contains('Já existe'));
    });

    test('avisa sobre feriado na data, sem bloquear o agendamento', () async {
      final controlador = novo(dia: DateTime(2026, 12, 25));
      await controlador.carregar();
      expect(controlador.feriadosNaData.single.nome, 'Natal');

      controlador.escolherData(DateTime(2026, 12, 4));
      expect(controlador.feriadosNaData.single.tipo, TipoFeriado.pessoal);

      controlador.escolherData(DateTime(2026, 12, 3));
      expect(controlador.feriadosNaData, isEmpty);

      controlador
        ..escolherPaciente(_ana)
        ..escolherData(DateTime(2026, 12, 25))
        ..escolherHorario((hora: 10, minuto: 0));
      expect(await controlador.salvar(), isA<Sucesso<Agendamento>>());
    });

    test('falha ao buscar feriados não impede o formulário', () async {
      feriados.proximoErro = const ErroAplicativo(
        TipoErro.semConexao,
        'Sem conexão.',
      );
      final controlador = novo(dia: DateTime(2026, 12, 4));
      await controlador.carregar();
      expect(controlador.erroCarga, isNull);
      expect(controlador.pacientesDisponiveis, [_ana]);
      expect(controlador.feriadosNaData, isEmpty);
    });

    test('recusa horário bloqueado e mostra o bloqueio do dia', () async {
      bloqueios.bloqueios.add(
        BloqueioAgenda(
          id: 'b1',
          inicio: DateTime(2026, 12, 3, 8),
          fim: DateTime(2026, 12, 3, 12),
          motivo: 'Congresso',
        ),
      );
      final controlador = novo(dia: DateTime(2026, 12, 3));
      await controlador.carregar();
      expect(controlador.bloqueiosNaData.single.id, 'b1');

      controlador
        ..escolherPaciente(_ana)
        ..escolherHorario((hora: 11, minuto: 30));
      expect(
        controlador.validar(),
        'Esse horário está bloqueado na agenda — Congresso. '
        'Escolha outro horário.',
      );
      expect(await controlador.salvar(), isA<Falha<Agendamento>>());
      expect(
        agendamentos.chamadas.where((c) => c.startsWith('criar')),
        isEmpty,
      );

      // Logo depois do fim do bloqueio é permitido.
      controlador.escolherHorario((hora: 12, minuto: 0));
      expect(controlador.validar(), isNull);

      controlador.escolherData(DateTime(2026, 12, 4));
      expect(controlador.bloqueiosNaData, isEmpty);
    });

    test('no bloqueio: muda só a situação, mas não reativa', () async {
      final dentro = _agendamento('a1', DateTime(2026, 12, 3, 9));
      agendamentos.agendamentos.add(dentro);
      bloqueios.bloqueios.add(
        BloqueioAgenda(
          id: 'b1',
          inicio: DateTime(2026, 12, 3),
          fim: DateTime(2026, 12, 4),
        ),
      );
      final controlador = ControladorFormularioAgendamento(
        agendamentos,
        pacientes,
        feriados: feriados,
        bloqueios: bloqueios,
        agendamentoId: 'a1',
        inicial: dentro,
        agora: _relogio,
      );
      await controlador.carregar();
      controlador.escolherStatus(StatusAgendamento.cancelado);
      expect(controlador.validar(), isNull);
      expect(await controlador.salvar(), isA<Sucesso<Agendamento>>());

      controlador.escolherStatus(StatusAgendamento.agendado);
      expect(controlador.validar(), contains('bloqueado'));
    });

    test('falha ao buscar bloqueios não impede o formulário', () async {
      bloqueios.proximoErro = const ErroAplicativo(
        TipoErro.semConexao,
        'Sem conexão.',
      );
      final controlador = novo(dia: DateTime(2026, 12, 3));
      await controlador.carregar();
      expect(controlador.erroCarga, isNull);
      expect(controlador.bloqueiosNaData, isEmpty);
    });

    test('edição de atendimento passado permite mudar só a situação', () async {
      final passado = _agendamento(
        'a1',
        DateTime(2026, 11, 30, 8),
        paciente: _bia,
      );
      agendamentos.agendamentos.add(passado);
      final controlador = ControladorFormularioAgendamento(
        agendamentos,
        pacientes,
        feriados: feriados,
        bloqueios: bloqueios,
        agendamentoId: 'a1',
        inicial: passado,
        agora: _relogio,
      );
      await controlador.carregar();
      expect(controlador.pacientesDisponiveis, contains(_bia));

      controlador.escolherStatus(StatusAgendamento.realizado);
      expect(await controlador.salvar(), isA<Sucesso<Agendamento>>());

      controlador.escolherHorario((
        hora: 9,
        minuto: 0,
      )); // reagendar para o passado
      expect(controlador.validar(), contains('futuros'));
    });

    test('edição sem dados iniciais busca pelo id', () async {
      final a = _agendamento('a1', DateTime(2026, 12, 2, 16), minutos: 45);
      agendamentos.agendamentos.add(a);
      final controlador = ControladorFormularioAgendamento(
        agendamentos,
        pacientes,
        feriados: feriados,
        bloqueios: bloqueios,
        agendamentoId: 'a1',
        agora: _relogio,
      );
      await controlador.carregar();
      expect(controlador.horario, (hora: 16, minuto: 0));
      expect(controlador.duracaoMinutos, 45);
      expect(controlador.paciente, _ana);
    });
  });

  group('ControladorAgenda', () {
    test('agrupa por dia e lista o dia selecionado em ordem', () async {
      final repositorio = RepositorioAgendamentoFalso(
        iniciais: [
          _agendamento('b', DateTime(2026, 12, 1, 15)),
          _agendamento('a', DateTime(2026, 12, 1, 9)),
          _agendamento('c', DateTime(2026, 12, 2, 9)),
        ],
      );
      final controlador = ControladorAgenda(
        repositorio,
        feriados: RepositorioFeriadosFalso(),
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: RepositorioConfiguracaoAgendaFalso(),
        hoje: DateTime(2026, 12, 1, 12),
      );
      await controlador.carregar();
      expect(controlador.doDiaSelecionado.map((a) => a.id), ['a', 'b']);
      expect(controlador.doDia(DateTime(2026, 12, 2)).single.id, 'c');

      controlador.selecionarDia(DateTime(2026, 12, 3));
      expect(controlador.doDiaSelecionado, isEmpty);
    });

    test('recarrega só ao trocar de mês', () async {
      final repositorio = RepositorioAgendamentoFalso();
      final controlador = ControladorAgenda(
        repositorio,
        feriados: RepositorioFeriadosFalso(),
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: RepositorioConfiguracaoAgendaFalso(),
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      await controlador.mudarMes(DateTime(2026, 12, 20));
      expect(repositorio.chamadas, ['listar']);
      await controlador.mudarMes(DateTime(2027, 1, 1));
      expect(repositorio.chamadas, ['listar', 'listar']);
    });

    test('feriados nacionais e personalizados do período', () async {
      final feriados = RepositorioFeriadosFalso(const [
        FeriadoPersonalizado(
          id: 'f1',
          nome: 'Aniversário da cidade',
          abrangencia: AbrangenciaFeriado.municipal,
          dia: 8,
          mes: 12,
        ),
      ]);
      final controlador = ControladorAgenda(
        RepositorioAgendamentoFalso(),
        feriados: feriados,
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: RepositorioConfiguracaoAgendaFalso(),
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      expect(controlador.feriadosIncompletos, isFalse);
      expect(
        controlador.feriadosDo(DateTime(2026, 12, 25)).single.nome,
        'Natal',
      );
      expect(
        controlador.feriadosDo(DateTime(2026, 12, 8)).single.tipo,
        TipoFeriado.municipal,
      );
      // Margem da grade: 1º de janeiro do ano seguinte também aparece.
      expect(controlador.feriadosDo(DateTime(2027, 1, 1)), isNotEmpty);
      expect(controlador.feriadosDoDiaSelecionado, isEmpty);

      // Os personalizados são buscados uma vez só.
      await controlador.mudarMes(DateTime(2027, 1, 1));
      expect(feriados.chamadas, ['listar']);
    });

    test('falha nos feriados personalizados mantém os nacionais', () async {
      final feriados = RepositorioFeriadosFalso()
        ..proximoErro = const ErroAplicativo(
          TipoErro.semConexao,
          'Sem conexão.',
        );
      final controlador = ControladorAgenda(
        RepositorioAgendamentoFalso(),
        feriados: feriados,
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: RepositorioConfiguracaoAgendaFalso(),
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      expect(controlador.carregou, isTrue);
      expect(controlador.feriadosIncompletos, isTrue);
      expect(controlador.feriadosDo(DateTime(2026, 12, 25)), isNotEmpty);

      // Nova tentativa na próxima carga.
      await controlador.carregar();
      expect(controlador.feriadosIncompletos, isFalse);
    });

    test('bloqueios do período, por dia', () async {
      final bloqueios = RepositorioBloqueiosFalso([
        BloqueioAgenda(
          id: 'b1',
          inicio: DateTime(2026, 12, 9, 14),
          fim: DateTime(2026, 12, 10, 10),
          motivo: 'Viagem',
        ),
      ]);
      final controlador = ControladorAgenda(
        RepositorioAgendamentoFalso(),
        feriados: RepositorioFeriadosFalso(),
        bloqueios: bloqueios,
        configuracao: RepositorioConfiguracaoAgendaFalso(),
        hoje: DateTime(2026, 12, 9),
      );
      await controlador.carregar();
      expect(controlador.bloqueiosDoDiaSelecionado.single.motivo, 'Viagem');
      expect(controlador.bloqueiosDo(DateTime(2026, 12, 10)), hasLength(1));
      expect(controlador.bloqueiosDo(DateTime(2026, 12, 11)), isEmpty);
      expect(controlador.bloqueiosIncompletos, isFalse);

      bloqueios.proximoErro = const ErroAplicativo(
        TipoErro.semConexao,
        'Sem conexão.',
      );
      await controlador.carregar();
      expect(controlador.carregou, isTrue);
      expect(controlador.bloqueiosIncompletos, isTrue);
    });

    test('ocupação do dia com a configuração do psicólogo', () async {
      final configuracao = RepositorioConfiguracaoAgendaFalso(
        ConfiguracaoAgenda.padrao.copiarCom(
          limites: const LimitesOcupacao(baixa: 10, moderada: 20, alta: 30),
        ),
      );
      final controlador = ControladorAgenda(
        RepositorioAgendamentoFalso(
          iniciais: [
            _agendamento('a', DateTime(2026, 12, 1, 9), minutos: 60),
            _agendamento('b', DateTime(2026, 12, 1, 14), minutos: 60),
          ],
        ),
        feriados: RepositorioFeriadosFalso(),
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: configuracao,
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      final o = controlador.ocupacaoDoDiaSelecionado!;
      expect((o.minutosAgendados, o.capacidadeMinutos), (120, 540));
      // 22% com limites 10/20/30 → alta.
      expect(o.nivel(controlador.limites!), NivelOcupacao.alta);
      expect(controlador.ocupacaoIndisponivel, isFalse);

      // A configuração é buscada uma vez por tela.
      await controlador.mudarMes(DateTime(2027, 1, 1));
      expect(configuracao.chamadas, ['buscar']);
    });

    test('sem a configuração, a ocupação não é exibida', () async {
      final configuracao = RepositorioConfiguracaoAgendaFalso()
        ..proximoErro = const ErroAplicativo(
          TipoErro.semConexao,
          'Sem conexão.',
        );
      final controlador = ControladorAgenda(
        RepositorioAgendamentoFalso(),
        feriados: RepositorioFeriadosFalso(),
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: configuracao,
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      expect(controlador.carregou, isTrue);
      expect(controlador.ocupacaoIndisponivel, isTrue);
      expect(controlador.ocupacaoDoDiaSelecionado, isNull);
      expect(controlador.limites, isNull);

      await controlador.carregar(); // nova tentativa
      expect(controlador.ocupacaoIndisponivel, isFalse);
    });

    test('erro de carga e exclusão', () async {
      final repositorio =
          RepositorioAgendamentoFalso(
              iniciais: [_agendamento('a', DateTime(2026, 12, 1, 9))],
            )
            ..proximoErro = const ErroAplicativo(
              TipoErro.semConexao,
              'Sem conexão.',
            );
      final controlador = ControladorAgenda(
        repositorio,
        feriados: RepositorioFeriadosFalso(),
        bloqueios: RepositorioBloqueiosFalso(),
        configuracao: RepositorioConfiguracaoAgendaFalso(),
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      expect(controlador.carregou, isFalse);
      expect(controlador.erro?.tipo, TipoErro.semConexao);

      await controlador.carregar();
      expect(
        await controlador.excluir(controlador.doDiaSelecionado.single),
        isTrue,
      );
      expect(controlador.doDiaSelecionado, isEmpty);
    });
  });
}
