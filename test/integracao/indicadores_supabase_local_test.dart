/// Integração REAL do [RepositorioIndicadoresSupabase] (função
/// `indicadores_agenda`) com o Supabase LOCAL: totais por situação, dados
/// reais, nenhum dado de paciente na resposta e isolamento entre
/// psicólogos. Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/dados/repositorios/repositorio_agendamento.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_indicadores.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_paciente.dart';
import 'package:agenda_nexo/dominio/calendario/resumo_indicadores.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;

  group(
    'RepositorioIndicadoresSupabase (Supabase local)',
    skip: local == null,
    () {
      late SupabaseClient clienteA;
      late SupabaseClient clienteB;
      late RepositorioIndicadoresSupabase indicadoresA;
      late RepositorioIndicadoresSupabase indicadoresB;

      final agora = DateTime.now();
      final dia = DateTime(agora.year, agora.month, agora.day + 15);
      DateTime as(int hora) => DateTime(dia.year, dia.month, dia.day, hora);

      T valor<T>(Resultado<T> r) => switch (r) {
        Sucesso(:final valor) => valor,
        Falha(:final erro) => fail('Esperava sucesso, veio $erro'),
      };

      setUpAll(() async {
        clienteA = await local!.usuarioConfirmado('indicadores.a');
        clienteB = await local.usuarioConfirmado('indicadores.b');
        indicadoresA = RepositorioIndicadoresSupabase(clienteA);
        indicadoresB = RepositorioIndicadoresSupabase(clienteB);

        final pacientes = RepositorioPacienteSupabase(clienteA);
        final agendamentos = RepositorioAgendamentoSupabase(clienteA);
        final p1 = valor(
          await pacientes.criar(
            DadosPaciente(
              nome: 'Paciente Reservado Um',
              telefone: '11977770001',
            ),
          ),
        );
        final p2 = valor(
          await pacientes.criar(
            DadosPaciente(
              nome: 'Paciente Reservado Dois',
              telefone: '11977770002',
            ),
          ),
        );
        Future<void> marcar(
          Paciente p,
          int hora,
          StatusAgendamento status,
        ) async {
          final a = valor(
            await agendamentos.criar(
              DadosAgendamento(
                pacienteId: p.id,
                inicio: as(hora),
                fim: as(hora).add(const Duration(minutes: 50)),
              ),
            ),
          );
          if (status != StatusAgendamento.agendado) {
            valor(
              await agendamentos.atualizar(
                a.id,
                DadosAgendamento(
                  pacienteId: p.id,
                  inicio: a.inicio,
                  fim: a.fim,
                  status: status,
                ),
              ),
            );
          }
        }

        await marcar(p1, 9, StatusAgendamento.realizado);
        await marcar(p2, 10, StatusAgendamento.realizado);
        await marcar(p1, 11, StatusAgendamento.falta);
        await marcar(p2, 14, StatusAgendamento.cancelado);
        await marcar(p1, 15, StatusAgendamento.agendado);
      });

      tearDownAll(() {
        clienteA.dispose();
        clienteB.dispose();
      });

      test('totais reais por situação e horário', () async {
        final i = valor(await indicadoresA.buscar(dia, dia));
        final r = ResumoIndicadores.calcular(de: dia, ate: dia, indicadores: i);
        expect(r.quantidade(StatusAgendamento.realizado), 2);
        expect(r.quantidade(StatusAgendamento.falta), 1);
        expect(r.quantidade(StatusAgendamento.cancelado), 1);
        expect(r.quantidade(StatusAgendamento.agendado), 1);
        expect(r.naoCancelados, 4);
        expect(r.minutosRealizados, 100);
        expect(r.taxaComparecimento, closeTo(66.7, 0.1));
        expect(i.porHora, {9: 1, 10: 1, 11: 1, 15: 1});
        expect(i.pacientesAtendidos, 2);
        expect(i.porDia.every((t) => t.dia == dia), isTrue);
      });

      test('pacientes novos contam pela data de cadastro', () async {
        final hoje = DateTime(agora.year, agora.month, agora.day);
        final i = valor(await indicadoresA.buscar(hoje, dia));
        expect(i.pacientesNovos, 2);
        expect(valor(await indicadoresA.buscar(dia, dia)).pacientesNovos, 0);
      });

      test(
        'a resposta não traz nomes, telefones nem ids de pacientes',
        () async {
          final d = dia.toIso8601String().substring(0, 10);
          final bruto = await clienteA.rpc<dynamic>(
            'indicadores_agenda',
            params: {'p_de': d, 'p_ate': d},
          );
          final texto = bruto.toString();
          expect(texto, isNot(contains('Reservado')));
          expect(texto, isNot(contains('1197777')));
          expect(texto, isNot(contains('paciente_id')));
        },
      );

      test('outro psicólogo não vê os atendimentos de A', () async {
        final i = valor(await indicadoresB.buscar(dia, dia));
        expect(i.porDia, isEmpty);
        expect(i.pacientesAtendidos, 0);
      });

      test('período inválido tem mensagem clara', () async {
        final r = await indicadoresA.buscar(
          dia,
          dia.subtract(const Duration(days: 1)),
        );
        expect(
          (r as Falha).erro.mensagem,
          'Período inválido para os indicadores.',
        );
        final longo = await indicadoresA.buscar(
          dia,
          dia.add(const Duration(days: 400)),
        );
        expect((longo as Falha).erro.tipo, TipoErro.dadosInvalidos);
      });
    },
  );
}
