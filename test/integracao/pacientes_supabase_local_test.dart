/// Teste de integração REAL do [RepositorioPacienteSupabase] contra o
/// Supabase LOCAL: CRUD, regras do banco e isolamento entre psicólogos.
/// Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_paciente.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;

  group(
    'RepositorioPacienteSupabase (Supabase local)',
    skip: local == null,
    () {
      late SupabaseClient clienteA;
      late SupabaseClient clienteB;
      late RepositorioPacienteSupabase repositorioA;
      late RepositorioPacienteSupabase repositorioB;
      late Paciente paciente;

      setUpAll(() async {
        clienteA = await local!.usuarioConfirmado('pacientes.a');
        clienteB = await local.usuarioConfirmado('pacientes.b');
        repositorioA = RepositorioPacienteSupabase(clienteA);
        repositorioB = RepositorioPacienteSupabase(clienteB);
      });

      tearDownAll(() {
        clienteA.dispose();
        clienteB.dispose();
      });

      T valor<T>(Resultado<T> r) => switch (r) {
        Sucesso(:final valor) => valor,
        Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
      };

      TipoErro tipoErro(Resultado<Object?> r) => switch (r) {
        Falha(:final erro) => erro.tipo,
        Sucesso() => fail('Esperava falha, veio sucesso'),
      };

      test('cria, lista e busca', () async {
        paciente = valor(
          await repositorioA.criar(
            DadosPaciente(
              nome: 'Paciente Fictício',
              telefone: '(11) 98888-7777',
              email: 'Ficticio@Exemplo.TEST',
            ),
          ),
        );
        expect(paciente.telefone, '11988887777');
        expect(paciente.email, 'ficticio@exemplo.test');
        expect(paciente.ativo, isTrue);

        expect(valor(await repositorioA.listar()), [paciente]);
        expect(valor(await repositorioA.buscar(paciente.id)), paciente);
      });

      test(
        'banco recusa dados inválidos mesmo sem a validação do app',
        () async {
          final r = await repositorioA.criar(
            DadosPaciente(nome: 'Telefone Curto', telefone: '123'),
          );
          expect(tipoErro(r), TipoErro.dadosInvalidos);
        },
      );

      test('atualiza e desativa', () async {
        final atualizado = valor(
          await repositorioA.atualizar(
            paciente.id,
            DadosPaciente(nome: 'Paciente Editado', telefone: '1133334444'),
          ),
        );
        expect(atualizado.nome, 'Paciente Editado');
        expect(atualizado.email, isNull);

        final inativo = valor(
          await repositorioA.definirAtivo(paciente.id, ativo: false),
        );
        expect(inativo.ativo, isFalse);
      });

      test('outro psicólogo não vê, não altera e não exclui', () async {
        expect(valor(await repositorioB.listar()), isEmpty);
        expect(
          tipoErro(await repositorioB.buscar(paciente.id)),
          TipoErro.naoEncontrado,
        );
        expect(
          tipoErro(
            await repositorioB.atualizar(
              paciente.id,
              DadosPaciente(nome: 'Invasor', telefone: '1133334444'),
            ),
          ),
          TipoErro.naoEncontrado,
        );
        expect(
          tipoErro(await repositorioB.excluir(paciente.id)),
          TipoErro.naoEncontrado,
        );
        expect(
          valor(await repositorioA.buscar(paciente.id)).nome,
          'Paciente Editado',
        );
      });

      test('paciente com agendamento não pode ser excluído', () async {
        final inicio = DateTime.now().toUtc().add(const Duration(days: 2));
        await clienteA.from('agendamentos').insert({
          'paciente_id': paciente.id,
          'inicio': inicio.toIso8601String(),
          'fim': inicio.add(const Duration(minutes: 50)).toIso8601String(),
        });

        expect(
          tipoErro(await repositorioA.excluir(paciente.id)),
          TipoErro.emUso,
        );
        expect(valor(await repositorioA.buscar(paciente.id)), isNotNull);
      });

      test('paciente sem agendamentos é excluído', () async {
        final outro = valor(
          await repositorioA.criar(
            DadosPaciente(nome: 'Para Excluir', telefone: '1133334444'),
          ),
        );
        expect(await repositorioA.excluir(outro.id), isA<Sucesso<void>>());
        expect(
          tipoErro(await repositorioA.buscar(outro.id)),
          TipoErro.naoEncontrado,
        );
        expect(
          tipoErro(await repositorioA.excluir(outro.id)),
          TipoErro.naoEncontrado,
        );
      });
    },
  );
}
