/// Teste de integração REAL do [RepositorioAgendamentoSupabase] contra o
/// Supabase LOCAL: CRUD, RN02, RN03, exclusão e isolamento entre psicólogos.
/// Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_agendamento.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_paciente.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;

  group('RepositorioAgendamentoSupabase (Supabase local)', skip: local == null, () {
    late SupabaseClient clienteA;
    late SupabaseClient clienteB;
    late RepositorioAgendamentoSupabase repositorioA;
    late RepositorioAgendamentoSupabase repositorioB;
    late Paciente pacienteA;
    late Paciente pacienteB;
    late Agendamento agendamento;

    // Amanhã, 10h (horário local), sem segundos.
    final agora = DateTime.now();
    final amanha10h = DateTime(agora.year, agora.month, agora.day + 1, 10);

    T valor<T>(Resultado<T> r) => switch (r) {
      Sucesso(:final valor) => valor,
      Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
    };

    ErroAplicativo falha(Resultado<Object?> r) => switch (r) {
      Falha(:final erro) => erro,
      Sucesso() => fail('Esperava falha, veio sucesso'),
    };

    DadosAgendamento dados(
      Paciente p,
      DateTime inicio, {
      int minutos = 50,
      StatusAgendamento status = StatusAgendamento.agendado,
    }) => DadosAgendamento(
      pacienteId: p.id,
      inicio: inicio,
      fim: inicio.add(Duration(minutes: minutos)),
      status: status,
    );

    setUpAll(() async {
      clienteA = await local!.usuarioConfirmado('agenda.a');
      clienteB = await local.usuarioConfirmado('agenda.b');
      repositorioA = RepositorioAgendamentoSupabase(clienteA);
      repositorioB = RepositorioAgendamentoSupabase(clienteB);
      pacienteA = valor(
        await RepositorioPacienteSupabase(clienteA)
            .criar(DadosPaciente(nome: 'Paciente A', telefone: '11988887777')),
      );
      pacienteB = valor(
        await RepositorioPacienteSupabase(clienteB)
            .criar(DadosPaciente(nome: 'Paciente B', telefone: '11988886666')),
      );
    });

    tearDownAll(() {
      clienteA.dispose();
      clienteB.dispose();
    });

    test('cria com o paciente embutido e horário preservado', () async {
      agendamento = valor(
        await repositorioA.criar(dados(pacienteA, amanha10h)),
      );
      expect(agendamento.inicio, amanha10h);
      expect(agendamento.duracao, const Duration(minutes: 50));
      expect(agendamento.paciente?.nome, 'Paciente A');
      expect(agendamento.status, StatusAgendamento.agendado);
      expect(agendamento.sincStatus, StatusSincronizacao.desativada);
    });

    test('lista por período', () async {
      final dia = DateTime(amanha10h.year, amanha10h.month, amanha10h.day);
      final lista = valor(
        await repositorioA.listarPeriodo(dia, dia.add(const Duration(days: 1))),
      );
      expect(lista.map((a) => a.id), [agendamento.id]);
      final outroDia = valor(
        await repositorioA.listarPeriodo(
          dia.add(const Duration(days: 1)),
          dia.add(const Duration(days: 2)),
        ),
      );
      expect(outroDia, isEmpty);
    });

    test('RN02: banco recusa horário passado', () async {
      final ontem = amanha10h.subtract(const Duration(days: 2));
      final erro = falha(await repositorioA.criar(dados(pacienteA, ontem)));
      expect(erro.mensagem, contains('já passou'));
    });

    test(
      'RN03: banco recusa sobreposição; cancelado libera o horário',
      () async {
        final sobreposto = amanha10h.add(const Duration(minutes: 30));
        final erro = falha(
          await repositorioA.criar(dados(pacienteA, sobreposto)),
        );
        expect(erro.mensagem, contains('Já existe'));

        // Encostado (começa quando o outro termina) é permitido.
        final seguinte = valor(
          await repositorioA.criar(
            dados(pacienteA, amanha10h.add(const Duration(minutes: 50))),
          ),
        );
        expect(seguinte.inicio, amanha10h.add(const Duration(minutes: 50)));

        // A lista do dia vem em ordem de horário (crescente).
        final dia = DateTime(amanha10h.year, amanha10h.month, amanha10h.day);
        final doDia = valor(
          await repositorioA.listarPeriodo(
            dia,
            dia.add(const Duration(days: 1)),
          ),
        );
        expect(doDia.map((a) => a.id), [agendamento.id, seguinte.id]);

        // Cancelar o primeiro libera o horário dele.
        valor(
          await repositorioA.atualizar(
            agendamento.id,
            dados(pacienteA, amanha10h, status: StatusAgendamento.cancelado),
          ),
        );
        final noLugar = valor(
          await repositorioA.criar(dados(pacienteA, amanha10h)),
        );
        expect(await repositorioA.excluir(noLugar), isA<Sucesso<void>>());
        expect(await repositorioA.excluir(seguinte), isA<Sucesso<void>>());
      },
    );

    test(
      'outro psicólogo não vê, não altera e não usa paciente alheio',
      () async {
        final dia = DateTime(amanha10h.year, amanha10h.month, amanha10h.day);
        expect(
          valor(
            await repositorioB.listarPeriodo(
              dia,
              dia.add(const Duration(days: 1)),
            ),
          ),
          isEmpty,
        );
        expect(
          falha(await repositorioB.buscar(agendamento.id)).tipo,
          TipoErro.naoEncontrado,
        );
        expect(
          falha(
            await repositorioB.atualizar(
              agendamento.id,
              dados(pacienteB, amanha10h),
            ),
          ).tipo,
          TipoErro.naoEncontrado,
        );
        expect(
          falha(await repositorioB.excluir(agendamento)).tipo,
          TipoErro.naoEncontrado,
        );
        expect(
          falha(await repositorioB.criar(dados(pacienteA, amanha10h))).mensagem,
          contains('Paciente inválido'),
        );
      },
    );

    test(
      'com evento no Google: marca como excluído e some das listas',
      () async {
        // Simula um agendamento que já foi enviado ao Google (sinc_versao > 0).
        final comEvento = Agendamento(
          id: agendamento.id,
          pacienteId: pacienteA.id,
          inicio: agendamento.inicio,
          fim: agendamento.fim,
          sincVersao: 1,
        );
        expect(await repositorioA.excluir(comEvento), isA<Sucesso<void>>());
        expect(
          falha(await repositorioA.buscar(agendamento.id)).tipo,
          TipoErro.naoEncontrado,
        );

        // O registro continua no banco (excluido_em) para a sincronização.
        final linha = await clienteA
            .from('agendamentos')
            .select('excluido_em')
            .eq('id', agendamento.id)
            .single();
        expect(linha['excluido_em'], isNotNull);
      },
    );
  });
}
