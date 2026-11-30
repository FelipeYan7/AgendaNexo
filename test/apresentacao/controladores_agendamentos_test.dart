import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/apresentacao/agendamentos/controladores/controlador_agenda.dart';
import 'package:agenda_nexo/apresentacao/agendamentos/controladores/controlador_formulario_agendamento.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_agendamento_falso.dart';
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

    setUp(() {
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
        hoje: DateTime(2026, 12, 1),
      );
      await controlador.carregar();
      await controlador.mudarMes(DateTime(2026, 12, 20));
      expect(repositorio.chamadas, ['listar']);
      await controlador.mudarMes(DateTime(2027, 1, 1));
      expect(repositorio.chamadas, ['listar', 'listar']);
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
