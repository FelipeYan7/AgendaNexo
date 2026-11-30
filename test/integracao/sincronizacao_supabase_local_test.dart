/// Integração REAL do [RepositorioSincronizacaoSupabase] com o Supabase LOCAL
/// (triggers de versão, RLS, fila), usando um Google Calendar FALSO em
/// memória. O Google real é validado manualmente com a conta do usuário.
/// Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_agendamento.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_paciente.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_sincronizacao.dart';
import 'package:agenda_nexo/dados/servicos/servico_calendario_google.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../falsos/google_falso.dart';
import 'apoio_supabase_local.dart';

import 'package:agenda_nexo/dados/servicos/servico_fila_sincronizacao.dart';

void main() {
  final local = SupabaseLocal.config;

  group(
    'Sincronização Google (Supabase local + Google falso)',
    skip: local == null,
    () {
      late SupabaseClient cliente;
      late RepositorioAgendamentoSupabase agendamentos;
      late CalendarioGoogleFalso google;
      late AutorizacaoGoogleFalsa autorizacao;
      late RepositorioSincronizacaoSupabase sinc;
      late Paciente paciente;
      late Agendamento a1;
      late Agendamento a2;

      final agora = DateTime.now();
      final amanha = DateTime(agora.year, agora.month, agora.day + 1, 9);

      T valor<T>(Resultado<T> r) => switch (r) {
        Sucesso(:final valor) => valor,
        Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
      };

      DadosAgendamento dados(
        DateTime inicio, {
        StatusAgendamento status = StatusAgendamento.agendado,
      }) => DadosAgendamento(
        pacienteId: paciente.id,
        inicio: inicio,
        fim: inicio.add(const Duration(minutes: 50)),
        status: status,
      );

      Future<Map<String, dynamic>> linha(String id) => cliente
          .from('agendamentos')
          .select('versao, sinc_status, sinc_versao, sinc_erro, excluido_em')
          .eq('id', id)
          .single();

      String eventoId(Agendamento a) => a.id.replaceAll('-', '');

      setUpAll(() async {
        cliente = await local!.usuarioConfirmado('sinc');
        agendamentos = RepositorioAgendamentoSupabase(cliente);
        google = CalendarioGoogleFalso();
        autorizacao = AutorizacaoGoogleFalsa(google);
        sinc = RepositorioSincronizacaoSupabase(
          ServicoFilaSincronizacao(cliente),
          autorizacao,
        );
        paciente = valor(
          await RepositorioPacienteSupabase(cliente).criar(
            DadosPaciente(
              nome: 'Paciente Sigiloso',
              telefone: '11988887777',
              email: 'sigiloso@exemplo.test',
            ),
          ),
        );
        // Criados ANTES de conectar: ficam com a sincronização desativada.
        a1 = valor(await agendamentos.criar(dados(amanha)));
        a2 = valor(
          await agendamentos.criar(dados(amanha.add(const Duration(hours: 2)))),
        );
      });

      tearDownAll(() => cliente.dispose());

      test('sem conexão, nada vai para a fila', () async {
        await sinc.carregarEstado();
        expect(sinc.situacao, SituacaoGoogle.desconectado);
        expect((await linha(a1.id))['sinc_status'], 'desativada');
        expect(sinc.pendentes, 0);
      });

      test('cancelar o consentimento não conecta', () async {
        autorizacao.concedeAoPedir = false;
        expect(await sinc.conectar(), isA<Falha<void>>());
        expect(sinc.situacao, SituacaoGoogle.desconectado);
        autorizacao.concedeAoPedir = true;
      });

      test(
        'conectar cria o calendário e envia os próximos atendimentos',
        () async {
          expect(await sinc.conectar(), isA<Sucesso<void>>());
          expect(sinc.situacao, SituacaoGoogle.conectado);
          expect(google.calendarios, hasLength(1));
          expect(google.eventos.keys, {eventoId(a1), eventoId(a2)});

          final integracao = await cliente
              .from('integracoes_google')
              .select('calendario_id, ativo')
              .single();
          expect(integracao['ativo'], isTrue);
          expect(integracao['calendario_id'], google.calendarios.single);

          final l = await linha(a1.id);
          expect(l['sinc_status'], 'sincronizado');
          expect(l['sinc_versao'], l['versao']);
          expect(sinc.pendentes, 0);
        },
      );

      test('reagendar marca pendente e atualiza o mesmo evento', () async {
        final novoInicio = amanha.add(const Duration(hours: 5));
        valor(await agendamentos.atualizar(a1.id, dados(novoInicio)));
        final antes = await linha(a1.id);
        expect(antes['sinc_status'], 'pendente');

        await sinc.sincronizar();
        final depois = await linha(a1.id);
        expect(depois['sinc_status'], 'sincronizado');
        expect(depois['sinc_versao'], antes['versao']);
        expect(
          google.eventos[eventoId(a1)]!.inicio.toUtc(),
          novoInicio.toUtc(),
        );
        expect(google.eventos, hasLength(2), reason: 'sem duplicar evento');
      });

      test('disparos simultâneos processam a fila uma vez só', () async {
        valor(
          await agendamentos.atualizar(
            a2.id,
            dados(amanha.add(const Duration(hours: 2, minutes: 30))),
          ),
        );
        google.chamadas.clear();
        // Ex.: abrir o app e salvar um agendamento ao mesmo tempo.
        await Future.wait([sinc.sincronizar(), sinc.sincronizar()]);
        expect(
          google.chamadas.where((c) => c == 'salvar:${eventoId(a2)}'),
          hasLength(1),
        );
        expect((await linha(a2.id))['sinc_status'], 'sincronizado');
      });

      test('falha temporária: marca erro, espera e tenta de novo', () async {
        valor(
          await agendamentos.atualizar(
            a2.id,
            dados(amanha.add(const Duration(hours: 3))),
          ),
        );
        google.falhas[eventoId(a2)] = const FalhaGoogle(
          TipoFalhaGoogle.limite,
          'HTTP 429',
        );
        expect(await sinc.sincronizar(), isA<Falha<void>>());
        final l = await linha(a2.id);
        expect(l['sinc_status'], 'erro');
        expect(l['sinc_erro'], 'HTTP 429');
        expect(sinc.comErro, 1);

        // Automática respeita a espera; manual tenta na hora.
        google.chamadas.clear();
        await sinc.sincronizar();
        expect(google.chamadas, isEmpty);
        expect(await sinc.sincronizar(interativo: true), isA<Sucesso<void>>());
        expect((await linha(a2.id))['sinc_status'], 'sincronizado');
        expect(sinc.comErro, 0);
      });

      test('token revogado (401): pede nova autorização', () async {
        valor(
          await agendamentos.atualizar(
            a2.id,
            dados(amanha.add(const Duration(hours: 4))),
          ),
        );
        google.falhas[eventoId(a2)] = const FalhaGoogle(
          TipoFalhaGoogle.semAutorizacao,
          'HTTP 401',
        );
        await sinc.sincronizar();
        expect(sinc.precisaAutorizar, isTrue);
        expect(autorizacao.tokensDescartados, 1);

        // Sem interação não há token; com o toque do usuário, reautoriza.
        // Alteração feita enquanto falta autorização: entra na contagem.
        valor(
          await agendamentos.atualizar(
            a1.id,
            dados(amanha.add(const Duration(hours: 6))),
          ),
        );
        await sinc.sincronizar();
        expect((await linha(a2.id))['sinc_status'], 'erro');
        expect(sinc.comErro, 1);
        expect(sinc.pendentes, 1, reason: 'o aviso mostra a contagem atual');
        await sinc.sincronizar(interativo: true);
        expect((await linha(a1.id))['sinc_status'], 'sincronizado');
        expect(sinc.precisaAutorizar, isFalse);
        expect((await linha(a2.id))['sinc_status'], 'sincronizado');
      });

      test('cancelar remove o evento do Google e mantém o registro', () async {
        valor(
          await agendamentos.atualizar(
            a2.id,
            dados(
              amanha.add(const Duration(hours: 4)),
              status: StatusAgendamento.cancelado,
            ),
          ),
        );
        await sinc.sincronizar();
        expect(google.eventos.containsKey(eventoId(a2)), isFalse);
        expect((await linha(a2.id))['sinc_status'], 'sincronizado');
      });

      test(
        'excluir: some da agenda, sai do Google e só então do banco',
        () async {
          final atual = valor(await agendamentos.buscar(a1.id));
          expect(atual.possuiEventoGoogle, isTrue);
          expect(await agendamentos.excluir(atual), isA<Sucesso<void>>());
          expect((await linha(a1.id))['excluido_em'], isNotNull);

          await sinc.sincronizar();
          expect(google.eventos.containsKey(eventoId(a1)), isFalse);
          final restantes = await cliente
              .from('agendamentos')
              .select('id')
              .eq('id', a1.id);
          expect(restantes, isEmpty);
        },
      );

      test('calendário apagado no Google: recria e reenvia', () async {
        final a3 = valor(
          await agendamentos.criar(dados(amanha.add(const Duration(hours: 6)))),
        );
        await sinc.sincronizar();
        expect(google.eventos.containsKey(eventoId(a3)), isTrue);

        google.calendarios.clear(); // o usuário apagou "Atendimentos"
        google.eventos.clear();
        await sinc.sincronizar();
        expect(google.calendarios, hasLength(1));
        expect(google.eventos.containsKey(eventoId(a3)), isTrue);
        final integracao = await cliente
            .from('integracoes_google')
            .select('calendario_id')
            .single();
        expect(integracao['calendario_id'], google.calendarios.single);
      });

      test('desconectar para a fila e desativa a sincronização', () async {
        expect(await sinc.desconectar(), isA<Sucesso<void>>());
        expect(sinc.situacao, SituacaoGoogle.desconectado);
        final novo = valor(
          await agendamentos.criar(dados(amanha.add(const Duration(hours: 8)))),
        );
        expect((await linha(novo.id))['sinc_status'], 'desativada');
        await sinc.sincronizar();
        expect(google.eventos.containsKey(eventoId(novo)), isFalse);
      });
    },
  );
}
