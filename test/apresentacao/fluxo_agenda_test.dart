import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dominio/calendario/feriados.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../falsos/repositorio_agendamento_falso.dart';
import '../falsos/repositorio_autenticacao_falso.dart';
import '../falsos/repositorio_bloqueios_falso.dart';
import '../falsos/repositorio_configuracao_agenda_falso.dart';
import '../falsos/repositorio_feriados_falso.dart';
import '../falsos/repositorio_indicadores_falso.dart';
import '../falsos/google_falso.dart';
import '../falsos/repositorio_paciente_falso.dart';

/// Fluxo das telas de agenda (RF02, RF11, RF12) e de agendamento (RF01,
/// RF09, RF10) com o app completo e repositórios falsos. Dados fictícios.
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Paciente(id: 'p1', nome: 'Ana Exemplo', telefone: '2133334444');
  final hoje = DateTime.now();
  final cedo = DateTime(hoje.year, hoje.month, hoje.day, 8);

  Future<RepositorioAgendamentoFalso> abrirApp(
    WidgetTester tester, {
    List<Agendamento> iniciais = const [],
    List<FeriadoPersonalizado> feriados = const [],
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioAgendamentoFalso(
      iniciais: iniciais,
      pacientes: const [ana],
    );
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(const [ana]),
        repositorioAgendamento: repositorio,
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(feriados),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    return repositorio;
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Agendamento deHoje(String id) => Agendamento(
    id: id,
    pacienteId: ana.id,
    paciente: ana,
    inicio: cedo,
    fim: cedo.add(const Duration(minutes: 50)),
  );

  testWidgets('agenda lista os atendimentos do dia selecionado', (
    tester,
  ) async {
    await abrirApp(tester, iniciais: [deHoje('a1')]);
    await tocar(tester, find.text('Ver agenda'));

    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Ana Exemplo'), findsOneWidget);
    expect(find.text('08:00 – 08:50'), findsOneWidget);
    // Ocupação na legenda e no resumo do dia. O texto depende de hoje:
    // jornada padrão de segunda a sexta, sem atendimento em feriado.
    final feriado = CalendarioFeriados.nacionais(hoje.year).any(
      (f) =>
          f.diaIndisponivel &&
          f.data == DateTime(hoje.year, hoje.month, hoje.day),
    );
    expect(find.text('Ocupação lotada'), findsOneWidget);
    expect(
      find.textContaining(
        hoje.weekday <= 5 && !feriado
            ? 'Ocupação 9% · Baixa (50 min de 9 h)'
            : 'agendados fora da jornada',
      ),
      findsOneWidget,
    );
  });

  testWidgets('excluir pela agenda pede confirmação', (tester) async {
    final repositorio = await abrirApp(tester, iniciais: [deHoje('a1')]);
    await tocar(tester, find.text('Ver agenda'));

    await tocar(tester, find.byTooltip('Ações do agendamento'));
    await tocar(tester, find.text('Excluir'));
    expect(find.text('Excluir agendamento?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(repositorio.agendamentos, hasLength(1));

    await tocar(tester, find.byTooltip('Ações do agendamento'));
    await tocar(tester, find.text('Excluir'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Excluir'));
    expect(repositorio.chamadas, contains('excluir:a1'));
    expect(find.text('Agendamento excluído.'), findsOneWidget);
    expect(find.text('Nenhum atendimento neste dia.'), findsOneWidget);
  });

  testWidgets('editar na mesma tela: marca como realizado', (tester) async {
    final repositorio = await abrirApp(tester, iniciais: [deHoje('a1')]);
    await tocar(tester, find.text('Ver agenda'));
    await tocar(tester, find.text('Ana Exemplo'));

    expect(find.text('Editar agendamento'), findsOneWidget);
    expect(find.textContaining('08:00'), findsWidgets);

    await tocar(tester, find.text('Agendado'));
    await tocar(tester, find.text('Realizado').last);
    await tocar(tester, find.text('Salvar alterações'));

    expect(repositorio.chamadas, contains('atualizar:a1:realizado'));
    expect(find.text('Agenda'), findsOneWidget);
    expect(find.text('Realizado'), findsOneWidget);
  });

  testWidgets('novo agendamento valida e escolhe o paciente', (tester) async {
    final repositorio = await abrirApp(tester);
    await tocar(tester, find.text('Cadastrar agendamento'));
    expect(find.text('Novo agendamento'), findsOneWidget);

    await tocar(tester, find.text('Agendar'));
    expect(find.text('Escolha o paciente.'), findsOneWidget);

    await tocar(tester, find.text('Escolher paciente'));
    expect(find.text('Cadastrar novo paciente'), findsOneWidget);
    await tocar(tester, find.text('Ana Exemplo'));
    expect(find.textContaining('Ana Exemplo'), findsOneWidget);

    await tocar(tester, find.text('Agendar'));
    expect(find.text('Escolha o horário.'), findsOneWidget);
    expect(repositorio.chamadas.where((c) => c.startsWith('criar')), isEmpty);
  });

  testWidgets('feriado de hoje aparece na agenda e avisa no agendamento', (
    tester,
  ) async {
    await abrirApp(
      tester,
      feriados: [
        FeriadoPersonalizado(
          id: 'f1',
          nome: 'Folga de teste',
          abrangencia: AbrangenciaFeriado.pessoal,
          data: DateTime(hoje.year, hoje.month, hoje.day),
        ),
      ],
    );
    await tocar(tester, find.text('Ver agenda'));
    expect(find.text('Feriado'), findsOneWidget); // legenda
    expect(find.text('Folga de teste · Folga pessoal'), findsOneWidget);

    // O novo agendamento parte do dia selecionado e só avisa.
    await tocar(tester, find.text('Novo agendamento'));
    expect(
      find.textContaining('Atenção: Folga de teste (folga pessoal)'),
      findsOneWidget,
    );
    expect(find.text('Agendar'), findsOneWidget);
  });
}
