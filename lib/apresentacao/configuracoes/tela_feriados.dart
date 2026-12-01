import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../dados/repositorios/repositorio_feriados.dart';
import '../../dominio/calendario/feriados.dart';
import '../../dominio/modelos/feriado_personalizado.dart';
import '../../nucleo/formatadores.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/espacos.dart';
import '../comum/componentes/dialogo_confirmacao.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/mensagens.dart';
import 'componentes/formulario_feriado.dart';
import 'controladores/controlador_feriados.dart';

/// Feriados do psicólogo: os nacionais (calculados, só consulta) e os
/// cadastrados por ele (estaduais, municipais e folgas pessoais).
class TelaFeriados extends StatefulWidget {
  const TelaFeriados({super.key});

  @override
  State<TelaFeriados> createState() => _TelaFeriadosState();
}

class _TelaFeriadosState extends State<TelaFeriados> {
  late final _controlador = ControladorFeriados(
    context.read<RepositorioFeriados>(),
  )..carregar();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _editar([FeriadoPersonalizado? atual]) async {
    final dados = await abrirFormularioFeriado(context, atual: atual);
    if (dados == null || !mounted) return;
    final r = await _controlador.salvar(dados, id: atual?.id);
    if (!mounted) return;
    switch (r) {
      case Sucesso():
        Mensagens.sucesso(
          context,
          atual == null ? 'Feriado cadastrado.' : 'Feriado atualizado.',
        );
      case Falha(:final erro):
        Mensagens.erro(context, erro.mensagem);
      case null:
        break;
    }
  }

  Future<void> _excluir(FeriadoPersonalizado feriado) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Excluir feriado?',
      mensagem: '"${feriado.nome}" deixará de aparecer na agenda.',
      acao: 'Excluir',
      destrutiva: true,
    );
    if (!ok || !mounted) return;
    final r = await _controlador.excluir(feriado);
    if (!mounted) return;
    switch (r) {
      case Sucesso():
        Mensagens.sucesso(context, 'Feriado excluído.');
      case Falha(:final erro):
        Mensagens.erro(context, erro.mensagem);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feriados')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _editar,
        icon: const Icon(Icons.add),
        label: const Text('Novo feriado'),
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
        titulo: 'Não foi possível carregar os feriados',
        mensagem: erro.mensagem,
        acao: 'Tentar novamente',
        aoAgir: _controlador.carregar,
      );
    }
    final textos = Theme.of(context).textTheme;
    final personalizados = _controlador.personalizados;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Espacos.lg,
        Espacos.lg,
        Espacos.lg,
        96,
      ),
      children: [
        Text('Seus feriados', style: textos.titleMedium),
        const SizedBox(height: Espacos.xs),
        Text(
          'Cadastre os feriados do seu estado e município e suas folgas. '
          'Eles aparecem na agenda e geram um aviso ao agendar, mas não '
          'impedem atendimentos.',
          style: textos.bodySmall,
        ),
        const SizedBox(height: Espacos.sm),
        if (personalizados.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Espacos.md),
            child: Text('Nenhum feriado cadastrado.'),
          ),
        for (final f in personalizados)
          Card(
            child: ListTile(
              onTap: () => _editar(f),
              leading: const Icon(Icons.event_busy_outlined),
              title: Text(f.nome),
              subtitle: Text('${f.abrangencia.tipo.rotulo} · ${_quando(f)}'),
              trailing: IconButton(
                tooltip: 'Excluir feriado',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _excluir(f),
              ),
            ),
          ),
        const SizedBox(height: Espacos.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'Feriados nacionais de ${_controlador.ano}',
                style: textos.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Ano anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _controlador.mudarAno(-1),
            ),
            IconButton(
              tooltip: 'Próximo ano',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _controlador.mudarAno(1),
            ),
          ],
        ),
        Text(
          'Calculados automaticamente. Pontos facultativos não contam como '
          'dia sem atendimento na ocupação.',
          style: textos.bodySmall,
        ),
        for (final f in _controlador.nacionaisDoAno)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              f.tipo == TipoFeriado.nacional
                  ? Icons.flag_outlined
                  : Icons.outlined_flag,
            ),
            title: Text(f.nome),
            subtitle: Text('${Formatadores.data(f.data)} · ${f.tipo.rotulo}'),
          ),
      ],
    );
  }

  static String _quando(FeriadoPersonalizado f) {
    if (f.anual) {
      final dia = f.dia!.toString().padLeft(2, '0');
      final mes = f.mes!.toString().padLeft(2, '0');
      return 'Todo ano em $dia/$mes';
    }
    return Formatadores.data(f.data!);
  }
}
