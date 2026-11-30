import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/apresentacao/pacientes/controladores/controlador_formulario_paciente.dart';
import 'package:agenda_nexo/apresentacao/pacientes/controladores/controlador_lista_pacientes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_paciente_falso.dart';

const _joao = Paciente(
  id: 'p1',
  nome: 'João Fictício',
  telefone: '11988887777',
  email: 'joao@exemplo.test',
);
const _ana = Paciente(id: 'p2', nome: 'Ana Exemplo', telefone: '2133334444');
const _inativa = Paciente(
  id: 'p3',
  nome: 'Carla Inativa',
  telefone: '3199998888',
  ativo: false,
);

void main() {
  group('ControladorListaPacientes', () {
    late RepositorioPacienteFalso repositorio;
    late ControladorListaPacientes controlador;

    setUp(() async {
      repositorio = RepositorioPacienteFalso([_joao, _ana, _inativa]);
      controlador = ControladorListaPacientes(repositorio);
      await controlador.carregar();
    });

    test('lista em ordem alfabética, ocultando inativos', () {
      expect(controlador.visiveis.map((p) => p.nome), [
        'Ana Exemplo',
        'João Fictício',
      ]);
      expect(controlador.quantidadeInativos, 1);
    });

    test('mostra inativos quando solicitado', () {
      controlador.alternarInativos(true);
      expect(controlador.visiveis, hasLength(3));
    });

    test('busca ignora acentos e encontra por telefone com máscara', () {
      controlador.definirBusca('joao');
      expect(controlador.visiveis.single.id, 'p1');
      controlador.definirBusca('(21) 3333');
      expect(controlador.visiveis.single.id, 'p2');
      controlador.definirBusca('exemplo.test');
      expect(controlador.visiveis.single.id, 'p1');
      controlador.definirBusca('ninguém');
      expect(controlador.visiveis, isEmpty);
    });

    test(
      'erro na primeira carga fica disponível para "tentar novamente"',
      () async {
        final outro = RepositorioPacienteFalso()
          ..proximoErro = const ErroAplicativo(
            TipoErro.semConexao,
            'Sem conexão.',
          );
        final controlador2 = ControladorListaPacientes(outro);
        await controlador2.carregar();
        expect(controlador2.carregou, isFalse);
        expect(controlador2.erro?.tipo, TipoErro.semConexao);

        await controlador2.carregar();
        expect(controlador2.carregou, isTrue);
        expect(controlador2.erro, isNull);
        expect(controlador2.semCadastros, isTrue);
      },
    );
  });

  group('ControladorFormularioPaciente', () {
    test('cria paciente com dados normalizados', () async {
      final repositorio = RepositorioPacienteFalso();
      final controlador = ControladorFormularioPaciente(repositorio);
      final r = await controlador.salvar(
        nome: ' Bia  Teste ',
        telefone: '(11) 98888-7777',
        email: '',
      );
      expect(r, isA<Sucesso<Paciente>>());
      expect(repositorio.chamadas, ['criar:Bia Teste:11988887777:null']);
    });

    test('edição sem dados iniciais busca pelo id', () async {
      final repositorio = RepositorioPacienteFalso([_ana]);
      final controlador = ControladorFormularioPaciente(
        repositorio,
        pacienteId: 'p2',
      );
      await controlador.carregar();
      expect(controlador.paciente, _ana);
    });

    test('paciente inexistente gera erro de carga', () async {
      final controlador = ControladorFormularioPaciente(
        RepositorioPacienteFalso(),
        pacienteId: 'x',
      );
      await controlador.carregar();
      expect(controlador.erroCarga?.tipo, TipoErro.naoEncontrado);
    });

    test('desativa e reativa', () async {
      final repositorio = RepositorioPacienteFalso([_ana]);
      final controlador = ControladorFormularioPaciente(
        repositorio,
        pacienteId: 'p2',
        inicial: _ana,
      );
      await controlador.alternarAtivo();
      expect(controlador.paciente!.ativo, isFalse);
      await controlador.alternarAtivo();
      expect(controlador.paciente!.ativo, isTrue);
    });

    test('exclusão de paciente com agendamentos expõe o erro', () async {
      final repositorio = RepositorioPacienteFalso([_ana])
        ..comAgendamentos.add('p2');
      final controlador = ControladorFormularioPaciente(
        repositorio,
        pacienteId: 'p2',
        inicial: _ana,
      );
      final r = await controlador.excluir();
      expect((r as Falha).erro.tipo, TipoErro.emUso);
      expect(controlador.erro?.tipo, TipoErro.emUso);
      expect(repositorio.pacientes, hasLength(1));
    });
  });
}
