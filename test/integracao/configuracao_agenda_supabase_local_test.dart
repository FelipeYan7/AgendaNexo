/// Integração REAL do [RepositorioConfiguracaoAgendaSupabase] com o Supabase
/// LOCAL: padrão sem linha gravada, upsert (criar e atualizar), validação no
/// banco e isolamento entre psicólogos.
/// Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/dados/repositorios/repositorio_configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/jornada.dart';
import 'package:agenda_nexo/dominio/modelos/limites_ocupacao.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;

  group(
    'RepositorioConfiguracaoAgendaSupabase (Supabase local)',
    skip: local == null,
    () {
      late SupabaseClient clienteA;
      late SupabaseClient clienteB;
      late RepositorioConfiguracaoAgendaSupabase repositorioA;
      late RepositorioConfiguracaoAgendaSupabase repositorioB;

      T valor<T>(Resultado<T> r) => switch (r) {
        Sucesso(:final valor) => valor,
        Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
      };

      setUpAll(() async {
        clienteA = await local!.usuarioConfirmado('config.a');
        clienteB = await local.usuarioConfirmado('config.b');
        repositorioA = RepositorioConfiguracaoAgendaSupabase(clienteA);
        repositorioB = RepositorioConfiguracaoAgendaSupabase(clienteB);
      });

      tearDownAll(() {
        clienteA.dispose();
        clienteB.dispose();
      });

      test('sem configuração gravada, devolve a padrão', () async {
        expect(valor(await repositorioA.buscar()), ConfiguracaoAgenda.padrao);
      });

      test('primeiro salvar cria; o segundo atualiza a mesma linha', () async {
        final sabado = ConfiguracaoAgenda.padrao.copiarCom(
          jornada: JornadaSemanal.padrao.comIntervalos(6, const [
            IntervaloJornada(540, 720),
          ]),
          uf: () => 'SP',
          municipio: () => 'São Caetano do Sul',
        );
        final criada = valor(await repositorioA.salvar(sabado));
        expect(criada, sabado);

        final atualizada = valor(
          await repositorioA.salvar(
            criada.copiarCom(
              limites: const LimitesOcupacao(baixa: 30, moderada: 60, alta: 90),
              fuso: 'America/Manaus',
              feriadosIndisponiveis: false,
            ),
          ),
        );
        expect(atualizada.limites.alta, 90);
        expect(valor(await repositorioA.buscar()), atualizada);

        final linhas = await clienteA
            .from('configuracoes_agenda')
            .select('psicologo_id');
        expect(linhas, hasLength(1), reason: 'upsert não duplica');
        expect(linhas.single['psicologo_id'], clienteA.auth.currentUser!.id);
      });

      test(
        'banco recusa jornada inválida mesmo sem a validação do app',
        () async {
          final invalida = ConfiguracaoAgenda.padrao.copiarCom(
            jornada: JornadaSemanal({
              1: const [IntervaloJornada(720, 480)],
            }),
          );
          final r = await repositorioA.salvar(invalida);
          expect((r as Falha).erro.tipo, TipoErro.dadosInvalidos);
          expect(valor(await repositorioA.buscar()).fuso, 'America/Manaus');
        },
      );

      test('outro psicólogo não vê nem altera a configuração de A', () async {
        expect(valor(await repositorioB.buscar()), ConfiguracaoAgenda.padrao);
        valor(await repositorioB.salvar(ConfiguracaoAgenda.padrao));
        expect(valor(await repositorioA.buscar()).fuso, 'America/Manaus');
        expect(valor(await repositorioB.buscar()).uf, isNull);
      });
    },
  );
}
