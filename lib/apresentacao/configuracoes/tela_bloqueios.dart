import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../dados/repositorios/repositorio_agendamento.dart';
import '../../dados/repositorios/repositorio_bloqueios.dart';
import '../../dominio/modelos/bloqueio_agenda.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/cores_aplicativo.dart';
import '../../nucleo/tema/espacos.dart';
import '../comum/componentes/dialogo_confirmacao.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/mensagens.dart';
import 'componentes/descricao_bloqueio.dart';
import 'componentes/formulario_bloqueio.dart';
import 'controladores/controlador_bloqueios.dart';

/// Bloqueios da agenda (férias, congressos...). Novos atendimentos não
/// podem ser marcados dentro deles; os já marcados são mantidos.
class TelaBloqueios extends StatefulWidget {
  const TelaBloqueios({super.key});

  @override
  State<TelaBloqueios> createState() => _TelaBloqueiosState();
}

class _TelaBloqueiosState extends State<TelaBloqueios> {
  late final _controlador = ControladorBloqueios(
    context.read<RepositorioBloqueios>(),
    context.read<RepositorioAgendamento>(),
  )..carregar();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _editar([BloqueioAgenda? atual]) async {
    final dados = await abrirFormularioBloqueio(
      context,
      atual: atual,
      atendimentosNoPeriodo: _controlador.atendimentosNoPeriodo,
    );
    if (dados == null || !mounted) return;
    final r = await _controlador.salvar(dados, id: atual?.id);
    if (!mounted) return;
    switch (r) {
      case Sucesso(:final valor):
        final mantidos = _controlador.atendimentosNo(valor).length;
        Mensagens.sucesso(
          context,
          [
            atual == null ? 'Bloqueio cadastrado.' : 'Bloqueio atualizado.',
            if (mantidos > 0) '${avisoAtendimentosMantidos(mantidos)}.',
          ].join(' '),
        );
      case Falha(:final erro):
        Mensagens.erro(context, erro.mensagem);
      case null:
        break;
    }
  }

  Future<void> _excluir(BloqueioAgenda bloqueio) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Excluir bloqueio?',
      mensagem:
          'O período ${descreverPeriodoBloqueio(bloqueio.inicio, bloqueio.fim)} '
          'volta a aceitar atendimentos.',
      acao: 'Excluir',
      destrutiva: true,
    );
    if (!ok || !mounted) return;
    final r = await _controlador.excluir(bloqueio);
    if (!mounted) return;
    switch (r) {
      case Sucesso():
        Mensagens.sucesso(context, 'Bloqueio excluído.');
      case Falha(:final erro):
        Mensagens.erro(context, erro.mensagem);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bloqueios da agenda')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _editar,
        icon: const Icon(Icons.add),
        label: const Text('Novo bloqueio'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListenableBuilder(
              listenable: _controlador,
              builder: (context, _) => _corpo(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _corpo(BuildContext context) {
    if (_controlador.carregandoDados && !_controlador.carregou) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      );
    }
    if (_controlador.erroCarga case final erro? when !_controlador.carregou) {
      return EstadoVazio(
        icone: Icons.cloud_off_outlined,
        titulo: 'Não foi possível carregar os bloqueios',
        mensagem: erro.mensagem,
        acao: 'Tentar novamente',
        aoAgir: _controlador.carregar,
      );
    }
    final textos = Theme.of(context).textTheme;
    final vigentes = _controlador.vigentes;
    final encerrados = _controlador.encerrados;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Espacos.lg,
        Espacos.lg,
        Espacos.lg,
        96,
      ),
      children: [
        Text(
          'Bloqueie períodos em que você não atende, como férias e '
          'congressos. Não será possível marcar atendimentos neles. '
          'Atendimentos já marcados no período não são cancelados.',
          style: textos.bodySmall,
        ),
        const SizedBox(height: Espacos.md),
        Text('Próximos e em andamento', style: textos.titleMedium),
        const SizedBox(height: Espacos.sm),
        if (vigentes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Espacos.md),
            child: Text('Nenhum bloqueio programado.'),
          ),
        for (final b in vigentes) _item(b),
        if (encerrados.isNotEmpty) ...[
          const SizedBox(height: Espacos.lg),
          Text('Encerrados', style: textos.titleMedium),
          const SizedBox(height: Espacos.sm),
          for (final b in encerrados) _item(b),
        ],
      ],
    );
  }

  Widget _item(BloqueioAgenda b) {
    final mantidos = _controlador.atendimentosNo(b).length;
    return Card(
      child: ListTile(
        onTap: () => _editar(b),
        leading: const Icon(Icons.block, semanticLabel: 'Bloqueio'),
        title: Text(descreverPeriodoBloqueio(b.inicio, b.fim)),
        subtitle: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: b.motivo ?? 'Sem descrição'),
              if (mantidos > 0)
                TextSpan(
                  text: '\n${avisoAtendimentosMantidos(mantidos)}',
                  style: const TextStyle(color: CoresAplicativo.alerta),
                ),
            ],
          ),
        ),
        trailing: IconButton(
          tooltip: 'Excluir bloqueio',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _excluir(b),
        ),
      ),
    );
  }
}
