import 'package:agenda_nexo/aplicativo/aplicativo.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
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

/// Testes de fluxo das telas de autenticação, com o app completo (tema,
/// roteador e redirecionamentos) e um repositório falso, sem rede.
void main() {
  Future<RepositorioAutenticacaoFalso> abrirApp(
    WidgetTester tester, {
    bool logado = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final autenticacao = RepositorioAutenticacaoFalso(autenticado: logado);
    await tester.pumpWidget(
      AplicativoAgendaNexo(
        repositorioAutenticacao: autenticacao,
        repositorioPaciente: RepositorioPacienteFalso(),
        repositorioAgendamento: RepositorioAgendamentoFalso(),
        repositorioSincronizacao: RepositorioSincronizacaoFalso(),
        repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaFalso(),
        repositorioFeriados: RepositorioFeriadosFalso(),
        repositorioBloqueios: RepositorioBloqueiosFalso(),
        repositorioIndicadores: RepositorioIndicadoresFalso(),
      ),
    );
    await tester.pumpAndSettle();
    return autenticacao;
  }

  Finder campo(String rotulo) => find.widgetWithText(TextFormField, rotulo);

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('sem sessão, o app abre no login', (tester) async {
    await abrirApp(tester);
    expect(find.text('Bem-vindo(a) de volta'), findsOneWidget);
  });

  testWidgets('com sessão, o app abre no início', (tester) async {
    await abrirApp(tester, logado: true);
    expect(find.text('Olá, Maria'), findsOneWidget);
  });

  testWidgets('login valida campos antes de chamar o servidor', (tester) async {
    final autenticacao = await abrirApp(tester);
    await tocar(tester, find.widgetWithText(FilledButton, 'Entrar'));

    expect(find.text('Informe o e-mail.'), findsOneWidget);
    expect(find.text('Informe a senha.'), findsOneWidget);
    expect(autenticacao.chamadas, isEmpty);
  });

  testWidgets('login com sucesso leva ao início', (tester) async {
    final autenticacao = await abrirApp(tester);
    await tester.enterText(campo('E-mail'), 'maria@exemplo.test');
    await tester.enterText(campo('Senha'), 'senha123');
    await tocar(tester, find.widgetWithText(FilledButton, 'Entrar'));

    expect(autenticacao.chamadas, ['entrar:maria@exemplo.test']);
    expect(find.text('Olá, Maria'), findsOneWidget);
  });

  testWidgets('credenciais inválidas mostram erro e permanecem no login', (
    tester,
  ) async {
    final autenticacao = await abrirApp(tester);
    autenticacao.resultadoEntrar = const Resultado.erro(
      ErroAplicativo(
        TipoErro.credenciaisInvalidas,
        'E-mail ou senha incorretos.',
      ),
    );
    await tester.enterText(campo('E-mail'), 'maria@exemplo.test');
    await tester.enterText(campo('Senha'), 'errada12');
    await tocar(tester, find.widgetWithText(FilledButton, 'Entrar'));

    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
    expect(find.text('Bem-vindo(a) de volta'), findsOneWidget);
  });

  testWidgets(
    'e-mail não confirmado leva à confirmação com e-mail preenchido',
    (tester) async {
      final autenticacao = await abrirApp(tester);
      autenticacao.resultadoEntrar = const Resultado.erro(
        ErroAplicativo(
          TipoErro.emailNaoConfirmado,
          'Confirme seu e-mail antes de entrar.',
        ),
      );
      await tester.enterText(campo('E-mail'), 'maria@exemplo.test');
      await tester.enterText(campo('Senha'), 'senha123');
      await tocar(tester, find.widgetWithText(FilledButton, 'Entrar'));

      expect(find.text('Confirme seu e-mail'), findsOneWidget);
      expect(find.text('maria@exemplo.test'), findsOneWidget);
    },
  );

  testWidgets('cadastro → código de confirmação → início', (tester) async {
    final autenticacao = await abrirApp(tester);
    await tocar(tester, find.widgetWithText(TextButton, 'Criar conta'));

    await tester.enterText(campo('Nome completo'), 'Maria Fictícia');
    await tester.enterText(campo('E-mail'), 'maria@exemplo.test');
    await tester.enterText(campo('Senha'), 'senha123');
    await tester.enterText(campo('Confirmar senha'), 'senha123');
    await tocar(tester, find.widgetWithText(FilledButton, 'Criar conta'));

    expect(autenticacao.chamadas, [
      'cadastrar:Maria Fictícia:maria@exemplo.test',
    ]);
    expect(find.text('Confirme seu e-mail'), findsOneWidget);

    await tester.enterText(campo('Código de confirmação'), '123456');
    await tocar(tester, find.widgetWithText(FilledButton, 'Confirmar'));

    expect(autenticacao.chamadas.last, 'confirmar:maria@exemplo.test:123456');
    expect(find.text('Olá, Maria'), findsOneWidget);
  });

  testWidgets('cadastro recusa senhas diferentes', (tester) async {
    final autenticacao = await abrirApp(tester);
    await tocar(tester, find.widgetWithText(TextButton, 'Criar conta'));

    await tester.enterText(campo('Nome completo'), 'Maria Fictícia');
    await tester.enterText(campo('E-mail'), 'maria@exemplo.test');
    await tester.enterText(campo('Senha'), 'senha123');
    await tester.enterText(campo('Confirmar senha'), 'outra123');
    await tocar(tester, find.widgetWithText(FilledButton, 'Criar conta'));

    expect(find.text('As senhas não conferem.'), findsOneWidget);
    expect(autenticacao.chamadas, isEmpty);
  });

  testWidgets('recuperação: e-mail → código → nova senha → início', (
    tester,
  ) async {
    final autenticacao = await abrirApp(tester);
    await tocar(tester, find.widgetWithText(TextButton, 'Esqueci minha senha'));

    await tester.enterText(campo('E-mail'), 'maria@exemplo.test');
    await tocar(tester, find.widgetWithText(FilledButton, 'Enviar código'));
    expect(find.widgetWithText(FilledButton, 'Validar código'), findsOneWidget);

    await tester.enterText(campo('Código recebido'), '654321');
    await tocar(tester, find.widgetWithText(FilledButton, 'Validar código'));
    expect(find.text('Defina uma nova senha'), findsOneWidget);

    await tester.enterText(campo('Nova senha'), 'novaSenha1');
    await tester.enterText(campo('Confirmar nova senha'), 'novaSenha1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Salvar nova senha'));

    expect(autenticacao.chamadas, [
      'solicitarRecuperacao:maria@exemplo.test',
      'verificarRecuperacao:maria@exemplo.test:654321',
      'novaSenha',
    ]);
    expect(find.text('Olá, Maria'), findsOneWidget);
  });

  testWidgets('sair pede confirmação e volta ao login', (tester) async {
    final autenticacao = await abrirApp(tester, logado: true);
    await tocar(tester, find.byTooltip('Sair'));
    expect(find.text('Sair da conta?'), findsOneWidget);

    await tocar(tester, find.widgetWithText(FilledButton, 'Sair'));
    expect(autenticacao.chamadas, ['sair']);
    expect(find.text('Bem-vindo(a) de volta'), findsOneWidget);
  });

  testWidgets('campo de senha permite mostrar e ocultar o texto', (
    tester,
  ) async {
    await abrirApp(tester);
    expect(find.byTooltip('Mostrar senha'), findsOneWidget);
    await tocar(tester, find.byTooltip('Mostrar senha'));
    expect(find.byTooltip('Ocultar senha'), findsOneWidget);
  });
}
