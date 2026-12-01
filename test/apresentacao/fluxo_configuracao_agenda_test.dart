import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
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

/// Tela de configuração da agenda com o app completo e repositórios falsos.
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  Future<RepositorioConfiguracaoAgendaFalso> abrirConfiguracao(
    WidgetTester tester, [
    ConfiguracaoAgenda? salva,
  ]) async {
    // Largura de celular (432 px lógicos) para pegar transbordamentos, e
    // altura suficiente para a lista inteira caber sem rolagem.
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioConfiguracaoAgendaFalso(salva);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: repositorio,
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    return repositorio;
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  /// Interruptor "Atende" do cartão de um dia.
  Finder interruptorDo(String dia) => find.descendant(
    of: find.ancestor(of: find.text(dia), matching: find.byType(Card)),
    matching: find.byType(Switch),
  );

  testWidgets('mostra a jornada padrão e o fim de semana identificado', (
    tester,
  ) async {
    await abrirConfiguracao(tester);
    expect(find.text('Horários de atendimento'), findsOneWidget);
    expect(find.text('Total: 45 h por semana'), findsOneWidget);
    expect(find.text('Fim de semana'), findsNWidgets(2));
    expect(find.text('Sem atendimento'), findsNWidgets(2));
    expect(find.text('Nenhuma alteração'), findsOneWidget);
  });

  testWidgets('liga o sábado e salva', (tester) async {
    final repositorio = await abrirConfiguracao(tester);
    await tocar(tester, interruptorDo('Sábado'));
    await tocar(tester, find.text('Salvar configuração'));
    expect(repositorio.chamadas, ['buscar', 'salvar']);
    expect(repositorio.salva?.jornada.atendeNo(6), isTrue);
    expect(repositorio.salva?.jornada.minutosNaSemana, 49 * 60);
    expect(find.text('Configuração da agenda salva.'), findsOneWidget);
    expect(find.text('Nenhuma alteração'), findsOneWidget);
  });

  testWidgets('sair com alterações pede confirmação', (tester) async {
    final repositorio = await abrirConfiguracao(tester);
    await tocar(tester, interruptorDo('Segunda-feira'));

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(find.text('Descartar alterações?'), findsNothing);
    expect(find.byType(Switch), findsWidgets, reason: 'continua na tela');

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tocar(tester, find.widgetWithText(FilledButton, 'Descartar'));
    expect(find.text('Google Agenda'), findsOneWidget);
    expect(repositorio.salva, isNull, reason: 'nada foi gravado');
  });

  testWidgets('carrega a configuração salva (UF e sábado)', (tester) async {
    final salva = ConfiguracaoAgenda.padrao.copiarCom(
      uf: () => 'SP',
      jornada: ConfiguracaoAgenda.padrao.jornada.comIntervalos(6, const []),
      feriadosIndisponiveis: false,
    );
    await abrirConfiguracao(tester, salva);
    expect(find.text('SP'), findsOneWidget);
    final interruptor = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(interruptor.value, isFalse);
  });
}
