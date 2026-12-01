import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../falsos/repositorio_agendamento_falso.dart';
import '../falsos/repositorio_autenticacao_falso.dart';
import '../falsos/repositorio_bloqueios_falso.dart';
import '../falsos/repositorio_configuracao_agenda_falso.dart';
import '../falsos/repositorio_feriados_falso.dart';
import '../falsos/repositorio_indicadores_falso.dart';
import '../falsos/google_falso.dart';
import '../falsos/repositorio_paciente_falso.dart';

/// Fluxo das telas de pacientes com o app completo (roteador, tema) e um
/// repositório falso em memória, sem rede. Dados fictícios.
void main() {
  Future<RepositorioPacienteFalso> abrirPacientes(
    WidgetTester tester, [
    List<Paciente> iniciais = const [],
  ]) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repositorio = RepositorioPacienteFalso(iniciais);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: RepositorioAutenticacaoFalso(
          autenticado: true,
        ),
        repositorioPaciente: repositorio,
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pacientes'));
    await tester.pumpAndSettle();
    return repositorio;
  }

  Finder campo(String rotulo) => find.widgetWithText(TextFormField, rotulo);

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('lista vazia oferece o cadastro', (tester) async {
    await abrirPacientes(tester);
    expect(find.text('Nenhum paciente cadastrado'), findsOneWidget);
    expect(find.text('Cadastrar paciente'), findsOneWidget);
  });

  testWidgets('cadastro valida, salva e volta à lista', (tester) async {
    final repositorio = await abrirPacientes(tester);
    await tocar(tester, find.text('Novo paciente'));

    await tocar(tester, find.widgetWithText(FilledButton, 'Cadastrar'));
    expect(find.text('Informe o nome.'), findsOneWidget);
    expect(find.text('Informe o telefone.'), findsOneWidget);
    expect(repositorio.chamadas, ['listar']);

    await tester.enterText(campo('Nome completo'), 'Bruno Fictício');
    await tester.enterText(campo('Telefone'), '11988887777');
    await tester.enterText(campo('E-mail (opcional)'), 'invalido');
    await tocar(tester, find.widgetWithText(FilledButton, 'Cadastrar'));
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);

    // Corrigir o campo apaga o erro enquanto se digita (sem sair do campo).
    await tester.enterText(campo('E-mail (opcional)'), 'bruno@exemplo.test');
    await tester.pump();
    expect(find.text('Informe um e-mail válido.'), findsNothing);

    await tester.enterText(campo('E-mail (opcional)'), '');
    await tocar(tester, find.widgetWithText(FilledButton, 'Cadastrar'));

    expect(
      repositorio.chamadas,
      contains('criar:Bruno Fictício:11988887777:null'),
    );
    expect(find.text('Paciente cadastrado.'), findsOneWidget);
    expect(find.text('Bruno Fictício'), findsOneWidget);
    expect(find.textContaining('(11) 98888-7777'), findsOneWidget);
  });

  testWidgets('edição preenche o formulário e salva', (tester) async {
    final repositorio = await abrirPacientes(tester, const [
      Paciente(id: 'p1', nome: 'Ana Exemplo', telefone: '2133334444'),
    ]);
    await tocar(tester, find.text('Ana Exemplo'));

    expect(find.text('Editar paciente'), findsOneWidget);
    expect(find.text('(21) 3333-4444'), findsOneWidget);

    await tester.enterText(campo('Nome completo'), 'Ana Exemplo Silva');
    await tocar(tester, find.text('Salvar alterações'));

    expect(
      repositorio.chamadas,
      contains('atualizar:p1:Ana Exemplo Silva:2133334444'),
    );
    expect(find.text('Ana Exemplo Silva'), findsOneWidget);
  });

  testWidgets('excluir pede confirmação; com agendamentos sugere desativar', (
    tester,
  ) async {
    final repositorio = await abrirPacientes(tester, const [
      Paciente(id: 'p1', nome: 'Ana Exemplo', telefone: '2133334444'),
    ]);
    repositorio.comAgendamentos.add('p1');
    await tocar(tester, find.text('Ana Exemplo'));

    await tocar(tester, find.byTooltip('Mais ações'));
    await tocar(tester, find.text('Excluir'));
    expect(find.text('Excluir paciente?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(repositorio.chamadas.where((c) => c.startsWith('excluir')), isEmpty);

    await tocar(tester, find.byTooltip('Mais ações'));
    await tocar(tester, find.text('Excluir'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Excluir'));
    expect(find.text('Este paciente possui agendamentos.'), findsOneWidget);

    // Desativa: volta à lista, onde o inativo fica oculto por padrão.
    await tocar(tester, find.byTooltip('Mais ações'));
    await tocar(tester, find.text('Desativar'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Desativar'));
    expect(find.text('Paciente desativado.'), findsOneWidget);
    expect(find.text('Ana Exemplo'), findsNothing);

    await tocar(tester, find.text('Mostrar inativos (1)'));
    expect(find.text('Ana Exemplo'), findsOneWidget);
    expect(find.text('Inativo'), findsOneWidget);
  });
}
