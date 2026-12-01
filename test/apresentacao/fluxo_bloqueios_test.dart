import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../falsos/google_falso.dart';
import '../falsos/repositorio_agendamento_falso.dart';
import '../falsos/repositorio_autenticacao_falso.dart';
import '../falsos/repositorio_bloqueios_falso.dart';
import '../falsos/repositorio_configuracao_agenda_falso.dart';
import '../falsos/repositorio_feriados_falso.dart';
import '../falsos/repositorio_indicadores_falso.dart';
import '../falsos/repositorio_paciente_falso.dart';

/// Tela Configurações → Bloqueios e bloqueios na agenda, com o app
/// completo e repositórios falsos. Dados fictícios.
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  const ana = Paciente(id: 'p1', nome: 'Ana Exemplo', telefone: '2133334444');
  final agora = DateTime.now();
  final hoje = DateTime(agora.year, agora.month, agora.day);

  final atendimentoDeHoje = Agendamento(
    id: 'a1',
    pacienteId: ana.id,
    paciente: ana,
    inicio: hoje.add(const Duration(hours: 8)),
    fim: hoje.add(const Duration(hours: 8, minutes: 50)),
  );

  Future<RepositorioBloqueiosFalso> abrirApp(
    WidgetTester tester, {
    List<BloqueioAgenda> bloqueios = const [],
  }) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioBloqueiosFalso(bloqueios);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(const [ana]),
        repositorioAgendamento: RepositorioAgendamentoFalso(
          iniciais: [atendimentoDeHoje],
          pacientes: const [ana],
          bloqueios: repositorio.bloqueios,
        ),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: repositorio,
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

  Future<void> abrirBloqueios(WidgetTester tester) async {
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Bloqueios'));
  }

  testWidgets('cria bloqueio de dia inteiro mantendo o atendimento', (
    tester,
  ) async {
    final repositorio = await abrirApp(tester);
    await abrirBloqueios(tester);
    expect(find.text('Nenhum bloqueio programado.'), findsOneWidget);

    await tocar(tester, find.text('Novo bloqueio'));
    expect(find.text('Dia inteiro'), findsOneWidget);
    // O atendimento já marcado aparece no aviso do formulário.
    expect(find.textContaining('Eles não serão cancelados'), findsOneWidget);
    expect(find.textContaining('Ana Exemplo'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Descrição (opcional)'),
      'Férias',
    );
    await tocar(tester, find.text('Salvar'));

    final criado = repositorio.bloqueios.single;
    expect(criado.inicio, hoje);
    expect(criado.fim, hoje.add(const Duration(days: 1)));
    expect(criado.motivo, 'Férias');
    expect(
      find.text(
        'Bloqueio cadastrado. 1 atendimento marcado neste período (mantido).',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('dia inteiro'), findsOneWidget);
    expect(find.textContaining('(mantido)'), findsWidgets);
  });

  testWidgets('bloqueio por horário e exclusão com confirmação', (
    tester,
  ) async {
    final repositorio = await abrirApp(tester);
    await abrirBloqueios(tester);
    await tocar(tester, find.text('Novo bloqueio'));
    await tocar(tester, find.text('Dia inteiro'));
    // Padrão por horário: 08:00 – 12:00 do dia escolhido.
    expect(find.text('Início: 08:00'), findsOneWidget);
    expect(find.text('Fim: 12:00'), findsOneWidget);
    await tocar(tester, find.text('Salvar'));

    final criado = repositorio.bloqueios.single;
    expect(criado.diaInteiro, isFalse);
    expect(criado.inicio, hoje.add(const Duration(hours: 8)));
    expect(find.textContaining('08:00 – 12:00'), findsOneWidget);

    await tocar(tester, find.byTooltip('Excluir bloqueio'));
    expect(find.text('Excluir bloqueio?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(repositorio.bloqueios, hasLength(1));

    await tocar(tester, find.byTooltip('Excluir bloqueio'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Excluir'));
    expect(repositorio.bloqueios, isEmpty);
    expect(find.text('Bloqueio excluído.'), findsOneWidget);
  });

  testWidgets('sobreposição é recusada antes de enviar', (tester) async {
    final repositorio = await abrirApp(
      tester,
      bloqueios: [
        BloqueioAgenda(
          id: 'b1',
          inicio: hoje,
          fim: hoje.add(const Duration(days: 1)),
        ),
      ],
    );
    await abrirBloqueios(tester);
    await tocar(tester, find.text('Novo bloqueio'));
    await tocar(tester, find.text('Salvar'));
    expect(
      find.text(
        'Já existe um bloqueio nesse período. Edite o bloqueio existente.',
      ),
      findsOneWidget,
    );
    expect(repositorio.chamadas.where((c) => c == 'criar'), isEmpty);
  });

  testWidgets('erro de carga com "tentar novamente"', (tester) async {
    final repositorio = await abrirApp(tester);
    await tocar(tester, find.byTooltip('Configurações'));
    repositorio.proximoErro = const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão.',
    );
    await tocar(tester, find.text('Bloqueios'));
    expect(find.text('Não foi possível carregar os bloqueios'), findsOneWidget);
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Nenhum bloqueio programado.'), findsOneWidget);
  });

  testWidgets('a agenda identifica o bloqueio do dia', (tester) async {
    await abrirApp(
      tester,
      bloqueios: [
        BloqueioAgenda(
          id: 'b1',
          inicio: hoje,
          fim: hoje.add(const Duration(days: 1)),
          motivo: 'Férias',
        ),
      ],
    );
    await tocar(tester, find.text('Ver agenda'));
    expect(find.text('Bloqueio'), findsOneWidget); // legenda
    expect(find.text('Bloqueado · dia inteiro · Férias'), findsOneWidget);
    // O atendimento que já existia continua na lista.
    expect(find.text('Ana Exemplo'), findsOneWidget);

    await tocar(tester, find.text('Novo agendamento'));
    expect(find.text('Dia bloqueado na agenda — Férias.'), findsOneWidget);
  });
}
