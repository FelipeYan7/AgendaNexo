import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_sincronizacao.dart';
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

/// Tela de configurações e gatilhos de sincronização, com repositórios
/// falsos (sem rede, sem Google).
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<(RepositorioSincronizacaoFalso, RepositorioAutenticacaoFalso)>
  abrirApp(WidgetTester tester, RepositorioSincronizacaoFalso sinc) async {
    // Altura suficiente para os botões do Google ficarem acima da SnackBar.
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final autenticacao = RepositorioAutenticacaoFalso(autenticado: true);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: autenticacao,
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: sinc,
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    return (sinc, autenticacao);
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('ao abrir, carrega o estado e tenta sincronizar sem popup', (
    tester,
  ) async {
    final (sinc, _) = await abrirApp(tester, RepositorioSincronizacaoFalso());
    expect(sinc.chamadas, ['carregarEstado', 'sincronizar:false']);
  });

  testWidgets('conectar e desconectar com confirmação', (tester) async {
    final (sinc, _) = await abrirApp(tester, RepositorioSincronizacaoFalso());
    await tocar(tester, find.byTooltip('Configurações'));

    expect(find.text('Não conectado'), findsOneWidget);
    await tocar(tester, find.text('Conectar Google Agenda'));
    expect(sinc.chamadas, contains('conectar'));
    expect(find.text('Conectado ao calendário "Atendimentos"'), findsOneWidget);
    expect(find.text('Tudo sincronizado.'), findsOneWidget);

    await tocar(tester, find.text('Sincronizar agora'));
    expect(sinc.chamadas, contains('sincronizar:true'));

    await tocar(tester, find.text('Desconectar'));
    expect(find.text('Desconectar o Google Agenda?'), findsOneWidget);
    await tocar(tester, find.widgetWithText(FilledButton, 'Desconectar'));
    expect(sinc.chamadas, contains('desconectar'));
    expect(find.text('Não conectado'), findsOneWidget);
  });

  testWidgets('sem Client ID, a integração aparece como indisponível', (
    tester,
  ) async {
    await abrirApp(
      tester,
      RepositorioSincronizacaoFalso(situacao: SituacaoGoogle.indisponivel),
    );
    await tocar(tester, find.byTooltip('Configurações'));
    expect(find.text('Indisponível neste ambiente'), findsOneWidget);
    expect(find.text('Conectar Google Agenda'), findsNothing);
  });

  testWidgets('agenda avisa pendências e sincroniza com um toque', (
    tester,
  ) async {
    final (sinc, _) = await abrirApp(
      tester,
      RepositorioSincronizacaoFalso(
        situacao: SituacaoGoogle.conectado,
        pendentes: 2,
      ),
    );
    await tocar(tester, find.text('Ver agenda'));
    expect(
      find.text('2 atendimentos aguardando envio ao Google Agenda.'),
      findsOneWidget,
    );
    await tocar(tester, find.text('Sincronizar'));
    expect(sinc.chamadas, contains('sincronizar:true'));
  });

  testWidgets('sair encerra a sessão do Google antes do logout', (
    tester,
  ) async {
    final (sinc, autenticacao) = await abrirApp(
      tester,
      RepositorioSincronizacaoFalso(),
    );
    await tocar(tester, find.byTooltip('Sair'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Sair'));
    expect(sinc.chamadas.last, 'encerrarSessao');
    expect(autenticacao.chamadas, ['sair']);
    expect(find.text('Bem-vindo(a) de volta'), findsOneWidget);
  });
}
