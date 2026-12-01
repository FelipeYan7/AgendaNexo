/// Integração REAL do [RepositorioFeriadosSupabase] com o Supabase LOCAL:
/// CRUD, ordem, unicidade por dia, validação no banco e isolamento entre
/// psicólogos. Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/dados/repositorios/repositorio_feriados.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;

  group(
    'RepositorioFeriadosSupabase (Supabase local)',
    skip: local == null,
    () {
      late SupabaseClient clienteA;
      late SupabaseClient clienteB;
      late RepositorioFeriadosSupabase repositorioA;
      late RepositorioFeriadosSupabase repositorioB;

      T valor<T>(Resultado<T> r) => switch (r) {
        Sucesso(:final valor) => valor,
        Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
      };

      final padroeira = DadosFeriado.anual(
        nome: 'Padroeira (teste)',
        abrangencia: AbrangenciaFeriado.municipal,
        dia: 8,
        mes: 12,
      );
      final folga = DadosFeriado.unico(
        nome: 'Folga (teste)',
        abrangencia: AbrangenciaFeriado.pessoal,
        data: DateTime(2027, 3, 15),
      );

      setUpAll(() async {
        clienteA = await local!.usuarioConfirmado('feriados.a');
        clienteB = await local.usuarioConfirmado('feriados.b');
        repositorioA = RepositorioFeriadosSupabase(clienteA);
        repositorioB = RepositorioFeriadosSupabase(clienteB);
      });

      tearDownAll(() {
        clienteA.dispose();
        clienteB.dispose();
      });

      test('cria anual e de data única; lista anuais primeiro', () async {
        final unico = valor(await repositorioA.criar(folga));
        expect(unico.data, DateTime(2027, 3, 15));
        expect(unico.anual, isFalse);

        final anual = valor(await repositorioA.criar(padroeira));
        expect((anual.dia, anual.mes), (8, 12));
        expect(anual.data, isNull);

        final lista = valor(await repositorioA.listar());
        expect(lista.map((f) => f.nome), [
          'Padroeira (teste)',
          'Folga (teste)',
        ]);
      });

      test('mesmo dia é recusado pelo banco', () async {
        final r = await repositorioA.criar(
          DadosFeriado.anual(
            nome: 'Outro (teste)',
            abrangencia: AbrangenciaFeriado.estadual,
            dia: 8,
            mes: 12,
          ),
        );
        expect(
          (r as Falha).erro.mensagem,
          'Já existe um feriado cadastrado nesse dia.',
        );
      });

      test('banco recusa data inválida mesmo sem a validação do app', () async {
        final r = await repositorioA.criar(
          DadosFeriado.anual(
            nome: 'Inválido (teste)',
            abrangencia: AbrangenciaFeriado.pessoal,
            dia: 31,
            mes: 4,
          ),
        );
        expect((r as Falha).erro.tipo, TipoErro.dadosInvalidos);
      });

      test('atualiza trocando de anual para data única', () async {
        final anual = valor(await repositorioA.listar())
            .firstWhere((f) => f.anual);
        final atualizado = valor(
          await repositorioA.atualizar(
            anual.id,
            DadosFeriado.unico(
              nome: 'Padroeira 2026 (teste)',
              abrangencia: AbrangenciaFeriado.municipal,
              data: DateTime(2026, 12, 8),
            ),
          ),
        );
        expect(atualizado.id, anual.id);
        expect(atualizado.anual, isFalse);
        expect(atualizado.dia, isNull);
        expect(atualizado.data, DateTime(2026, 12, 8));
      });

      test('outro psicólogo não vê, não altera e não exclui', () async {
        expect(valor(await repositorioB.listar()), isEmpty);
        final deA = valor(await repositorioA.listar()).first;

        final alterar = await repositorioB.atualizar(deA.id, padroeira);
        expect((alterar as Falha).erro.tipo, TipoErro.naoEncontrado);
        final excluir = await repositorioB.excluir(deA.id);
        expect((excluir as Falha).erro.tipo, TipoErro.naoEncontrado);

        // B pode usar o mesmo dia: a unicidade é por psicólogo.
        valor(await repositorioB.criar(padroeira));
        expect(valor(await repositorioA.listar()), hasLength(2));
      });

      test('exclui; excluir de novo informa que não existe', () async {
        final todos = valor(await repositorioA.listar());
        for (final f in todos) {
          valor(await repositorioA.excluir(f.id));
        }
        expect(valor(await repositorioA.listar()), isEmpty);
        final r = await repositorioA.excluir(todos.first.id);
        expect((r as Falha).erro.tipo, TipoErro.naoEncontrado);
      });
    },
  );
}
