import 'package:agenda_nexo/apresentacao/configuracoes/controladores/controlador_bloqueios.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_agendamento_falso.dart';
import '../falsos/repositorio_bloqueios_falso.dart';

/// "Agora" fixo: segunda-feira, 30/11/2026, 10:00.
final _agora = DateTime(2026, 11, 30, 10);

const _ana = Paciente(id: 'p1', nome: 'Ana Exemplo', telefone: '2133334444');

Agendamento _atendimento(
  String id,
  DateTime inicio, {
  StatusAgendamento status = StatusAgendamento.agendado,
}) => Agendamento(
  id: id,
  pacienteId: _ana.id,
  paciente: _ana,
  inicio: inicio,
  fim: inicio.add(const Duration(minutes: 50)),
  status: status,
);

void main() {
  late RepositorioBloqueiosFalso bloqueios;
  late RepositorioAgendamentoFalso agendamentos;
  late ControladorBloqueios controlador;

  final passado = BloqueioAgenda(
    id: 'antigo',
    inicio: DateTime(2026, 10, 1),
    fim: DateTime(2026, 10, 3),
    motivo: 'Congresso',
  );
  final congresso = BloqueioAgenda(
    id: 'b1',
    inicio: DateTime(2026, 12, 8, 8),
    fim: DateTime(2026, 12, 8, 12),
  );

  setUp(() {
    bloqueios = RepositorioBloqueiosFalso([congresso, passado]);
    agendamentos = RepositorioAgendamentoFalso(
      iniciais: [
        _atendimento('a1', DateTime(2026, 12, 8, 9)),
        _atendimento('a2', DateTime(2026, 12, 8, 11, 30)), // invade o fim
        _atendimento('a3', DateTime(2026, 12, 8, 12)), // logo depois
        _atendimento(
          'a4',
          DateTime(2026, 12, 8, 10),
          status: StatusAgendamento.cancelado,
        ),
      ],
      pacientes: const [_ana],
      agora: () => _agora,
    );
    controlador = ControladorBloqueios(
      bloqueios,
      agendamentos,
      agora: () => _agora,
    );
  });

  test(
    'separa vigentes e encerrados e lista os atendimentos mantidos',
    () async {
      await controlador.carregar();
      expect(controlador.vigentes, [congresso]);
      expect(controlador.encerrados, [passado]);
      expect(controlador.atendimentosNo(congresso).map((a) => a.id), [
        'a1',
        'a2',
      ]);
      expect(controlador.atendimentosNo(passado), isEmpty);
    },
  );

  test('falha ao buscar atendimentos não impede a tela', () async {
    agendamentos.proximoErro = const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão.',
    );
    await controlador.carregar();
    expect(controlador.carregou, isTrue);
    expect(controlador.vigentes, [congresso]);
    expect(controlador.atendimentosNo(congresso), isEmpty);
  });

  test('erro de carga fica disponível para "tentar novamente"', () async {
    bloqueios.proximoErro = const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão.',
    );
    await controlador.carregar();
    expect(controlador.carregou, isFalse);
    expect(controlador.erroCarga?.tipo, TipoErro.semConexao);
    await controlador.carregar();
    expect(controlador.carregou, isTrue);
  });

  test('atendimentos no período de um bloqueio em edição', () async {
    final lista = await controlador.atendimentosNoPeriodo(
      DadosBloqueio.diasInteiros(
        primeiro: DateTime(2026, 12, 8),
        ultimo: DateTime(2026, 12, 8),
      ),
    );
    expect(lista.map((a) => a.id), ['a1', 'a2', 'a3']);
    expect(
      await controlador.atendimentosNoPeriodo(
        DadosBloqueio(
          inicio: DateTime(2026, 12, 8, 12),
          fim: DateTime(2026, 12, 8, 8),
        ),
      ),
      isEmpty,
    );
  });

  test('cria sem cancelar atendimentos, edita e exclui', () async {
    await controlador.carregar();
    final ferias = DadosBloqueio.diasInteiros(
      primeiro: DateTime(2026, 12, 21),
      ultimo: DateTime(2027, 1, 3),
      motivo: 'Férias',
    );
    final criado = await controlador.salvar(ferias);
    expect(criado, isA<Sucesso<BloqueioAgenda>>());
    expect(controlador.vigentes, hasLength(2));
    expect(
      agendamentos.agendamentos.where(
        (a) => a.status == StatusAgendamento.cancelado,
      ),
      hasLength(1),
      reason: 'nenhum atendimento é cancelado automaticamente',
    );

    final id = (criado as Sucesso<BloqueioAgenda>).valor.id;
    final editado = DadosBloqueio.diasInteiros(
      primeiro: DateTime(2026, 12, 22),
      ultimo: DateTime(2027, 1, 3),
      motivo: 'Férias coletivas',
    );
    expect(
      await controlador.salvar(editado, id: id),
      isA<Sucesso<BloqueioAgenda>>(),
    );
    expect(controlador.vigentes.last.motivo, 'Férias coletivas');

    expect(
      await controlador.excluir(controlador.vigentes.last),
      isA<Sucesso<void>>(),
    );
    expect(controlador.vigentes, [congresso]);
  });

  test('recusa sobreposição e período inválido antes de enviar', () async {
    await controlador.carregar();
    bloqueios.chamadas.clear();

    final sobreposto = await controlador.salvar(
      DadosBloqueio(
        inicio: DateTime(2026, 12, 8, 11),
        fim: DateTime(2026, 12, 8, 14),
      ),
    );
    expect(sobreposto, isA<Falha<BloqueioAgenda>>());
    expect(controlador.erro?.mensagem, contains('Já existe um bloqueio'));

    final invertido = await controlador.salvar(
      DadosBloqueio(
        inicio: DateTime(2026, 12, 9, 12),
        fim: DateTime(2026, 12, 9, 8),
      ),
    );
    expect(invertido, isA<Falha<BloqueioAgenda>>());
    expect(bloqueios.chamadas, isEmpty);

    // Editar o próprio bloqueio não conta como sobreposição.
    final r = await controlador.salvar(
      DadosBloqueio(
        inicio: DateTime(2026, 12, 8, 8),
        fim: DateTime(2026, 12, 8, 13),
      ),
      id: congresso.id,
    );
    expect(r, isA<Sucesso<BloqueioAgenda>>());
  });
}
