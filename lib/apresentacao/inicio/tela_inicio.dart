import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../aplicativo/rotas.dart';
import '../../nucleo/tema/espacos.dart';
import '../../dados/repositorios/repositorio_autenticacao.dart';
import '../../dados/repositorios/repositorio_sincronizacao.dart';
import '../comum/componentes/dialogo_confirmacao.dart';

/// Tela inicial (Tela 1): "Cadastrar agendamento" (RF01), "Ver agenda"
/// (RF02), acesso aos pacientes, configurações e logout.
///
/// É a raiz da área logada: dispara a sincronização com o Google ao abrir o
/// app e ao voltar ao primeiro plano.
class TelaInicio extends StatefulWidget {
  const TelaInicio({super.key});

  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio> {
  late final RepositorioSincronizacao _sinc = context
      .read<RepositorioSincronizacao>();
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // Depois do primeiro quadro: carregarEstado notifica os ouvintes, e
    // notificar durante a construção da tela é proibido pelo Flutter.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _sinc.carregarEstado().then((_) => _sinc.sincronizar()),
    );
    _ciclo = AppLifecycleListener(onResume: _sinc.sincronizar);
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _confirmarSaida(BuildContext context) async {
    final autenticacao = context.read<RepositorioAutenticacao>();
    final sair = await confirmarAcao(
      context,
      titulo: 'Sair da conta?',
      mensagem: 'Você precisará entrar novamente para acessar sua agenda.',
      acao: 'Sair',
    );
    if (!sair) return;
    await _sinc.encerrarSessao();
    await autenticacao.sair();
  }

  @override
  Widget build(BuildContext context) {
    final autenticacao = context.watch<RepositorioAutenticacao>();
    final textos = Theme.of(context).textTheme;
    final nome = autenticacao.nomeUsuario?.split(' ').first ?? 'psicólogo(a)';

    return Scaffold(
      appBar: AppBar(
        title: const Text('AgendaNexo'),
        actions: [
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Rotas.configuracoes),
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmarSaida(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Espacos.larguraMaximaConteudo,
            ),
            child: ListView(
              padding: const EdgeInsets.all(Espacos.lg),
              children: [
                Text('Olá, $nome', style: textos.headlineSmall),
                const SizedBox(height: Espacos.xs),
                Text(autenticacao.emailUsuario ?? '', style: textos.bodyMedium),
                const SizedBox(height: Espacos.xl),
                // RF01
                FilledButton.icon(
                  onPressed: () => context.push(Rotas.novoAgendamento),
                  icon: const Icon(Icons.event_available),
                  label: const Text('Cadastrar agendamento'),
                ),
                const SizedBox(height: Espacos.md),
                // RF02
                OutlinedButton.icon(
                  onPressed: () => context.push(Rotas.agenda),
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Ver agenda'),
                ),
                const SizedBox(height: Espacos.lg),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Espacos.md,
                      vertical: Espacos.sm,
                    ),
                    leading: const Icon(Icons.people_outline),
                    title: const Text('Pacientes'),
                    subtitle: const Text('Cadastre e consulte seus pacientes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Rotas.pacientes),
                  ),
                ),
                const SizedBox(height: Espacos.sm),
                // RF03
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Espacos.md,
                      vertical: Espacos.sm,
                    ),
                    leading: const Icon(Icons.insights_outlined),
                    title: const Text('Indicadores'),
                    subtitle: const Text(
                      'Ocupação, comparecimento e horários do mês',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Rotas.indicadores),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
