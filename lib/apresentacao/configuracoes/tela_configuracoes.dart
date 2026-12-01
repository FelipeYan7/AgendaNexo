import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../aplicativo/rotas.dart';
import '../../nucleo/formatadores.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/cores_aplicativo.dart';
import '../../nucleo/tema/espacos.dart';
import '../../dados/repositorios/repositorio_sincronizacao.dart';
import '../comum/componentes/mensagens.dart';
import '../comum/componentes/dialogo_confirmacao.dart';

/// Configurações: agenda (jornada, ocupação, localidade), feriados,
/// bloqueios e Google Agenda.
class TelaConfiguracoes extends StatelessWidget {
  const TelaConfiguracoes({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(Espacos.lg),
              children: [
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Espacos.md,
                      vertical: Espacos.sm,
                    ),
                    leading: const Icon(Icons.event_note_outlined),
                    title: const Text('Agenda'),
                    subtitle: const Text(
                      'Horários de atendimento, cores de ocupação e localidade',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Rotas.configuracaoAgenda),
                  ),
                ),
                const SizedBox(height: Espacos.md),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Espacos.md,
                      vertical: Espacos.sm,
                    ),
                    leading: const Icon(Icons.event_busy_outlined),
                    title: const Text('Feriados'),
                    subtitle: const Text(
                      'Feriados nacionais e os do seu estado e município',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Rotas.feriados),
                  ),
                ),
                const SizedBox(height: Espacos.md),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: Espacos.md,
                      vertical: Espacos.sm,
                    ),
                    leading: const Icon(Icons.block),
                    title: const Text('Bloqueios'),
                    subtitle: const Text(
                      'Férias, congressos e outros períodos sem atendimento',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Rotas.bloqueios),
                  ),
                ),
                const SizedBox(height: Espacos.md),
                const _CartaoGoogle(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartaoGoogle extends StatefulWidget {
  const _CartaoGoogle();

  @override
  State<_CartaoGoogle> createState() => _CartaoGoogleState();
}

class _CartaoGoogleState extends State<_CartaoGoogle> {
  @override
  void initState() {
    super.initState();
    // Atualiza situação e pendências ao abrir (inclusive quando a tela é
    // aberta direto pelo endereço, sem passar pela inicial).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RepositorioSincronizacao>().carregarEstado();
    });
  }

  Future<void> _executar(
    BuildContext context,
    Future<Resultado<void>> Function() acao,
    String sucesso,
  ) async {
    final r = await acao();
    if (!context.mounted) return;
    switch (r) {
      case Sucesso():
        Mensagens.sucesso(context, sucesso);
      case Falha(:final erro):
        Mensagens.erro(context, erro.mensagem);
    }
  }

  Future<void> _desconectar(
    BuildContext context,
    RepositorioSincronizacao sinc,
  ) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Desconectar o Google Agenda?',
      mensagem:
          'Novos atendimentos deixam de ser enviados. Os eventos já enviados '
          'continuam no calendário "Atendimentos" do Google; se quiser, '
          'exclua esse calendário pelo próprio Google Agenda.',
      acao: 'Desconectar',
    );
    if (ok && context.mounted) {
      await _executar(context, sinc.desconectar, 'Google Agenda desconectado.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sinc = context.watch<RepositorioSincronizacao>();
    final textos = Theme.of(context).textTheme;

    final (icone, cor, situacao) = switch (sinc.situacao) {
      SituacaoGoogle.indisponivel => (
        Icons.block,
        CoresAplicativo.textoSecundario,
        'Indisponível neste ambiente',
      ),
      SituacaoGoogle.desconectado => (
        Icons.cloud_off_outlined,
        CoresAplicativo.textoSecundario,
        'Não conectado',
      ),
      SituacaoGoogle.conectado => (
        Icons.cloud_done_outlined,
        CoresAplicativo.sucesso,
        'Conectado ao calendário "Atendimentos"',
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espacos.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Google Agenda', style: textos.titleMedium),
            const SizedBox(height: Espacos.sm),
            Row(
              children: [
                Icon(icone, color: cor, size: 20),
                const SizedBox(width: Espacos.sm),
                Expanded(child: Text(situacao)),
              ],
            ),
            const SizedBox(height: Espacos.md),
            Text(
              'Os atendimentos são copiados para um calendário próprio, '
              '"Atendimentos", com o título genérico "Atendimento" e apenas o '
              'horário: nome, telefone e e-mail dos pacientes não são '
              'enviados. O app não acessa sua agenda pessoal.',
              style: textos.bodySmall,
            ),
            if (sinc.situacao == SituacaoGoogle.indisponivel) ...[
              const SizedBox(height: Espacos.sm),
              Text(
                'Configure GOOGLE_WEB_CLIENT_ID no arquivo de ambiente para '
                'habilitar a integração.',
                style: textos.bodySmall,
              ),
            ],
            if (sinc.situacao == SituacaoGoogle.conectado) ...[
              const SizedBox(height: Espacos.md),
              _ResumoFila(sinc: sinc),
            ],
            if (sinc.ultimoErro case final erro?) ...[
              const SizedBox(height: Espacos.sm),
              Text(
                erro.mensagem,
                style: const TextStyle(color: CoresAplicativo.erro),
              ),
            ],
            const SizedBox(height: Espacos.md),
            if (sinc.situacao == SituacaoGoogle.desconectado)
              FilledButton.icon(
                onPressed: sinc.sincronizando
                    ? null
                    : () => _executar(
                        context,
                        sinc.conectar,
                        'Google Agenda conectado.',
                      ),
                icon: const Icon(Icons.link),
                label: const Text('Conectar Google Agenda'),
              ),
            if (sinc.situacao == SituacaoGoogle.conectado) ...[
              FilledButton.icon(
                onPressed: sinc.sincronizando
                    ? null
                    : () => _executar(
                        context,
                        () => sinc.sincronizar(interativo: true),
                        'Sincronização concluída.',
                      ),
                icon: sinc.sincronizando
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                label: Text(
                  sinc.sincronizando ? 'Sincronizando...' : 'Sincronizar agora',
                ),
              ),
              const SizedBox(height: Espacos.sm),
              OutlinedButton.icon(
                onPressed: sinc.sincronizando
                    ? null
                    : () => _desconectar(context, sinc),
                icon: const Icon(Icons.link_off),
                label: const Text('Desconectar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResumoFila extends StatelessWidget {
  const _ResumoFila({required this.sinc});

  final RepositorioSincronizacao sinc;

  @override
  Widget build(BuildContext context) {
    final ultima = sinc.ultimaSincronizacao;
    final linhas = [
      if (sinc.pendentes == 0 && sinc.comErro == 0)
        'Tudo sincronizado.'
      else ...[
        if (sinc.pendentes > 0) 'Aguardando envio: ${sinc.pendentes}',
        if (sinc.comErro > 0)
          'Com erro (será tentado de novo): ${sinc.comErro}',
      ],
      if (sinc.precisaAutorizar)
        'Toque em "Sincronizar agora" para autorizar o acesso neste aparelho.',
      if (ultima != null)
        'Última sincronização: ${Formatadores.data(ultima)}, '
            '${Formatadores.hora(ultima)}',
    ];
    return Text(
      linhas.join('\n'),
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
