import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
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

/// Tela Configurações → Feriados com o app completo e repositórios falsos.
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<RepositorioFeriadosFalso> abrirFeriados(
    WidgetTester tester, [
    List<FeriadoPersonalizado> iniciais = const [],
  ]) async {
    // Largura de celular e altura para a lista inteira caber.
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioFeriadosFalso(iniciais);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: repositorio,
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feriados'));
    await tester.pumpAndSettle();
    return repositorio;
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('mostra os nacionais do ano e o estado vazio', (tester) async {
    await abrirFeriados(tester);
    final ano = DateTime.now().year;
    expect(find.text('Nenhum feriado cadastrado.'), findsOneWidget);
    expect(find.text('Feriados nacionais de $ano'), findsOneWidget);
    expect(find.text('Tiradentes'), findsOneWidget);

    await tocar(tester, find.byTooltip('Próximo ano'));
    expect(find.text('Feriados nacionais de ${ano + 1}'), findsOneWidget);
  });

  testWidgets('cadastra um feriado municipal anual', (tester) async {
    final repositorio = await abrirFeriados(tester);
    await tocar(tester, find.text('Novo feriado'));

    // Nome vazio: erro no próprio formulário, nada enviado.
    await tocar(tester, find.text('Salvar'));
    expect(find.textContaining('nome'), findsWidgets);
    expect(repositorio.chamadas, ['listar']);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nome'),
      'Aniversário da cidade',
    );
    await tocar(tester, find.text('1').last); // dia
    await tocar(tester, find.text('4').last);
    await tocar(tester, find.text('Janeiro'));
    await tocar(tester, find.text('Dezembro').last);
    await tocar(tester, find.text('Salvar'));

    expect(repositorio.feriados.single.dia, 4);
    expect(repositorio.feriados.single.mes, 12);
    expect(
      repositorio.feriados.single.abrangencia,
      AbrangenciaFeriado.municipal,
    );
    expect(find.text('Feriado cadastrado.'), findsOneWidget);
    expect(find.text('Aniversário da cidade'), findsOneWidget);
    expect(find.text('Feriado municipal · Todo ano em 04/12'), findsOneWidget);
  });

  testWidgets('dia repetido mostra o erro do banco', (tester) async {
    await abrirFeriados(tester, const [
      FeriadoPersonalizado(
        id: 'f1',
        nome: 'Padroeira',
        abrangencia: AbrangenciaFeriado.municipal,
        dia: 1,
        mes: 1,
      ),
    ]);
    await tocar(tester, find.text('Novo feriado'));
    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Outro');
    await tocar(tester, find.text('Salvar'));
    expect(
      find.text('Já existe um feriado cadastrado nesse dia.'),
      findsOneWidget,
    );
  });

  testWidgets('edita e exclui com confirmação', (tester) async {
    final repositorio = await abrirFeriados(tester, const [
      FeriadoPersonalizado(
        id: 'f1',
        nome: 'Padroeira',
        abrangencia: AbrangenciaFeriado.municipal,
        dia: 8,
        mes: 12,
      ),
    ]);
    await tocar(tester, find.text('Padroeira'));
    expect(find.text('Editar feriado'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Nome'),
      'Nossa Senhora',
    );
    await tocar(tester, find.text('Salvar'));
    expect(repositorio.feriados.single.nome, 'Nossa Senhora');
    expect(find.text('Feriado atualizado.'), findsOneWidget);

    await tocar(tester, find.byTooltip('Excluir feriado'));
    expect(find.text('Excluir feriado?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(repositorio.feriados, hasLength(1));

    await tocar(tester, find.byTooltip('Excluir feriado'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Excluir'));
    expect(repositorio.feriados, isEmpty);
    expect(find.text('Feriado excluído.'), findsOneWidget);
  });

  testWidgets('erro de carga com "tentar novamente"', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repositorio = RepositorioFeriadosFalso();
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: repositorio,
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Configurações'));
    repositorio.proximoErro = const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão.',
    );
    await tocar(tester, find.text('Feriados'));
    expect(find.text('Não foi possível carregar os feriados'), findsOneWidget);
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Nenhum feriado cadastrado.'), findsOneWidget);
  });
}
