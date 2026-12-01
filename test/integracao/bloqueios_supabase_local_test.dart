/// Integração REAL do [RepositorioBloqueiosSupabase] com o Supabase LOCAL:
/// CRUD, sobreposição, validação no banco, regra do trigger nos
/// agendamentos (mensagem traduzida) e isolamento entre psicólogos.
/// Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/dados/repositorios/repositorio_agendamento.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_bloqueios.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_paciente.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;

  group(
    'RepositorioBloqueiosSupabase (Supabase local)',
    skip: local == null,
    () {
      late SupabaseClient clienteA;
      late SupabaseClient clienteB;
      late RepositorioBloqueiosSupabase bloqueiosA;
      late RepositorioBloqueiosSupabase bloqueiosB;
      late RepositorioAgendamentoSupabase agendamentosA;
      late Paciente paciente;

      // Daqui a 20 dias, à meia-noite local: longe de "agora" (RN02).
      final agora = DateTime.now();
      final dia = DateTime(agora.year, agora.month, agora.day + 20);
      DateTime as(int hora, [int minuto = 0]) =>
          DateTime(dia.year, dia.month, dia.day, hora, minuto);

      T valor<T>(Resultado<T> r) => switch (r) {
        Sucesso(:final valor) => valor,
        Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
      };
      ErroAplicativo falha<T>(Resultado<T> r) => switch (r) {
        Falha(:final erro) => erro,
        Sucesso() => fail('Esperava falha, veio sucesso'),
      };

      DadosAgendamento atendimento(
        DateTime inicio, {
        StatusAgendamento status = StatusAgendamento.agendado,
      }) => DadosAgendamento(
        pacienteId: paciente.id,
        inicio: inicio,
        fim: inicio.add(const Duration(minutes: 50)),
        status: status,
      );

      late Agendamento existente;

      setUpAll(() async {
        clienteA = await local!.usuarioConfirmado('bloqueios.a');
        clienteB = await local.usuarioConfirmado('bloqueios.b');
        bloqueiosA = RepositorioBloqueiosSupabase(clienteA);
        bloqueiosB = RepositorioBloqueiosSupabase(clienteB);
        agendamentosA = RepositorioAgendamentoSupabase(clienteA);
        paciente = valor(
          await RepositorioPacienteSupabase(clienteA).criar(
            DadosPaciente(nome: 'Paciente Bloqueio', telefone: '11988885555'),
          ),
        );
        // Marcado antes de existir o bloqueio.
        existente = valor(await agendamentosA.criar(atendimento(as(9))));
      });

      tearDownAll(() {
        clienteA.dispose();
        clienteB.dispose();
      });

      test('cria bloqueio por horário sem cancelar o atendimento', () async {
        final b = valor(
          await bloqueiosA.criar(
            DadosBloqueio(inicio: as(8), fim: as(12), motivo: 'Congresso'),
          ),
        );
        expect(b.inicio, as(8));
        expect(b.fim, as(12));
        expect(b.motivo, 'Congresso');
        expect(
          valor(await agendamentosA.buscar(existente.id)).status,
          StatusAgendamento.agendado,
        );
      });

      test('banco recusa atendimento novo ou movido para o bloqueio', () async {
        final novo = falha(await agendamentosA.criar(atendimento(as(10))));
        expect(
          novo.mensagem,
          'Esse horário está bloqueado na agenda. Escolha outro horário.',
        );

        final depois = valor(await agendamentosA.criar(atendimento(as(12))));
        final movido = falha(
          await agendamentosA.atualizar(depois.id, atendimento(as(11, 30))),
        );
        expect(movido.mensagem, contains('bloqueado'));
      });

      test('muda só a situação, mas não reativa no bloqueio', () async {
        valor(
          await agendamentosA.atualizar(
            existente.id,
            atendimento(as(9), status: StatusAgendamento.cancelado),
          ),
        );
        final reativar = falha(
          await agendamentosA.atualizar(existente.id, atendimento(as(9))),
        );
        expect(reativar.mensagem, contains('bloqueado'));
      });

      test(
        'sobreposição e período inválido são recusados pelo banco',
        () async {
          final sobreposto = falha(
            await bloqueiosA.criar(DadosBloqueio(inicio: as(11), fim: as(14))),
          );
          expect(
            sobreposto.mensagem,
            'Já existe um bloqueio nesse período. Edite o bloqueio existente.',
          );
          final invertido = falha(
            await bloqueiosA.criar(DadosBloqueio(inicio: as(18), fim: as(17))),
          );
          expect(invertido.tipo, TipoErro.dadosInvalidos);
        },
      );

      test('lista por período e edita', () async {
        final ferias = valor(
          await bloqueiosA.criar(
            DadosBloqueio.diasInteiros(
              primeiro: dia.add(const Duration(days: 2)),
              ultimo: dia.add(const Duration(days: 4)),
            ),
          ),
        );
        expect(ferias.diaInteiro, isTrue);
        expect(valor(await bloqueiosA.listar()), hasLength(2));
        final doDia = valor(
          await bloqueiosA.listar(
            de: dia,
            ate: dia.add(const Duration(days: 1)),
          ),
        );
        expect(doDia.single.motivo, 'Congresso');

        final editado = valor(
          await bloqueiosA.atualizar(
            ferias.id,
            DadosBloqueio(
              inicio: ferias.inicio,
              fim: ferias.fim,
              motivo: 'Férias',
            ),
          ),
        );
        expect(editado.motivo, 'Férias');
      });

      test('outro psicólogo não vê, não altera e não é afetado', () async {
        expect(valor(await bloqueiosB.listar()), isEmpty);
        final deA = valor(await bloqueiosA.listar()).first;
        expect(
          falha(
            await bloqueiosB.atualizar(
              deA.id,
              DadosBloqueio(inicio: as(8), fim: as(9)),
            ),
          ).tipo,
          TipoErro.naoEncontrado,
        );
        expect(
          falha(await bloqueiosB.excluir(deA.id)).tipo,
          TipoErro.naoEncontrado,
        );
        // B pode bloquear o mesmo período (a regra é por psicólogo).
        valor(
          await bloqueiosB.criar(DadosBloqueio(inicio: as(8), fim: as(12))),
        );
      });

      test('sem o bloqueio, o horário volta a aceitar atendimentos', () async {
        for (final b in valor(await bloqueiosA.listar())) {
          valor(await bloqueiosA.excluir(b.id));
        }
        expect(valor(await bloqueiosA.listar()), isEmpty);
        valor(await agendamentosA.atualizar(existente.id, atendimento(as(9))));
        valor(await agendamentosA.criar(atendimento(as(10))));
      });
    },
  );
}
