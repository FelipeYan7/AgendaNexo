import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/indicadores_agenda.dart';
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

/// Tela de indicadores (RF03) com o app completo e repositórios falsos.
void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  final agora = DateTime.now();
  DateTime noMes(int dia) => DateTime(agora.year, agora.month, dia);

  Future<RepositorioIndicadoresFalso> abrirIndicadores(
    WidgetTester tester,
    IndicadoresAgenda dados,
  ) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioIndicadoresFalso(dados);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: repositorio,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indicadores'));
    await tester.pumpAndSettle();
    return repositorio;
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('mostra números e gráficos do mês', (tester) async {
    await abrirIndicadores(
      tester,
      IndicadoresAgenda(
        porDia: [
          TotalDiaSituacao(
            dia: noMes(1),
            status: StatusAgendamento.realizado,
            quantidade: 3,
            minutos: 150,
          ),
          TotalDiaSituacao(
            dia: noMes(1),
            status: StatusAgendamento.falta,
            quantidade: 1,
            minutos: 50,
          ),
          TotalDiaSituacao(
            dia: noMes(2),
            status: StatusAgendamento.cancelado,
            quantidade: 1,
            minutos: 50,
          ),
        ],
        porHora: const {9: 3, 14: 1},
        pacientesAtendidos: 2,
        pacientesNovos: 1,
      ),
    );

    expect(find.text('Atendimentos'), findsOneWidget);
    expect(find.text('4'), findsWidgets); // não cancelados
    expect(find.text('75%'), findsOneWidget); // comparecimento 3 de 4
    expect(find.text('20%'), findsOneWidget); // cancelamentos 1 de 5
    expect(find.text('2 h 30 min atendidas'), findsOneWidget);
    expect(find.text('9 h'), findsOneWidget); // horário mais procurado
    expect(find.text('Ocupação do mês'), findsOneWidget);
    expect(find.text('Ocupação por dia'), findsOneWidget);
    expect(find.text('Atendimentos por situação'), findsOneWidget);
    expect(find.text('Atendimentos por dia da semana'), findsOneWidget);
    expect(find.text('Horário de início'), findsOneWidget);
    expect(find.textContaining('nenhum dado de paciente'), findsOneWidget);

    // Tabela do gráfico de horários.
    await tocar(tester, find.text('Ver em tabela').last);
    expect(find.text('9 h: 3 atendimentos'), findsOneWidget);
  });

  testWidgets('mês sem atendimentos e navegação entre meses', (tester) async {
    final repositorio = await abrirIndicadores(tester, IndicadoresAgenda.vazio);
    expect(find.text('Nenhum atendimento neste mês.'), findsOneWidget);
    expect(find.text('Horário de início'), findsNothing);
    expect(find.text('Ocupação por dia'), findsNothing);
    expect(find.text('Atendimentos por situação'), findsNothing);

    await tocar(tester, find.byTooltip('Próximo mês'));
    expect(repositorio.chamadas, hasLength(2));
  });

  testWidgets('erro com "tentar novamente"', (tester) async {
    final repositorio = RepositorioIndicadoresFalso()
      ..proximoErro = const ErroAplicativo(TipoErro.semConexao, 'Sem conexão.');
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: repositorio,
      ),
    );
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Indicadores'));
    expect(
      find.text('Não foi possível carregar os indicadores'),
      findsOneWidget,
    );
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Nenhum atendimento neste mês.'), findsOneWidget);
  });
}
