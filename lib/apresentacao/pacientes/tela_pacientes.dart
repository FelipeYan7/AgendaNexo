import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../aplicativo/rotas.dart';
import '../../nucleo/formatadores.dart';
import '../../nucleo/tema/cores_aplicativo.dart';
import '../../nucleo/tema/espacos.dart';
import '../../dados/repositorios/repositorio_paciente.dart';
import '../../dominio/modelos/paciente.dart';
import '../comum/componentes/estado_vazio.dart';
import 'controladores/controlador_lista_pacientes.dart';

/// Lista de pacientes com busca, filtro de inativos e acesso ao cadastro.
class TelaPacientes extends StatefulWidget {
  const TelaPacientes({super.key});

  @override
  State<TelaPacientes> createState() => _TelaPacientesState();
}

class _TelaPacientesState extends State<TelaPacientes> {
  late final _controlador = ControladorListaPacientes(
    context.read<RepositorioPaciente>(),
  )..carregar();
  final _busca = TextEditingController();

  @override
  void dispose() {
    _controlador.dispose();
    _busca.dispose();
    super.dispose();
  }

  /// Abre o formulário e recarrega a lista se algo mudou.
  Future<void> _abrir(String rota, {Paciente? paciente}) async {
    final retorno = await context.push<Object>(rota, extra: paciente);
    if (retorno != null) await _controlador.carregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pacientes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrir(Rotas.novoPaciente),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Novo paciente'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _controlador,
              builder: (context, _) => _conteudo(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _conteudo(BuildContext context) {
    if (_controlador.carregandoInicial) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      );
    }
    if (_controlador.erro != null && !_controlador.carregou) {
      return EstadoVazio(
        icone: Icons.cloud_off_outlined,
        titulo: 'Não foi possível carregar os pacientes',
        mensagem: _controlador.erro!.mensagem,
        acao: 'Tentar novamente',
        aoAgir: _controlador.carregar,
      );
    }
    if (_controlador.semCadastros) {
      return EstadoVazio(
        icone: Icons.people_outline,
        titulo: 'Nenhum paciente cadastrado',
        mensagem: 'Cadastre seus pacientes para agendar atendimentos.',
        acao: 'Cadastrar paciente',
        aoAgir: () => _abrir(Rotas.novoPaciente),
      );
    }

    final pacientes = _controlador.visiveis;
    return RefreshIndicator(
      onRefresh: _controlador.carregar,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _Filtros(controlador: _controlador, campoBusca: _busca),
          if (_controlador.erro != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Espacos.md),
              child: Text(
                _controlador.erro!.mensagem,
                style: const TextStyle(color: CoresAplicativo.erro),
              ),
            ),
          if (pacientes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Espacos.xl),
              child: Text(
                'Nenhum paciente encontrado.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final p in pacientes)
            _ItemPaciente(
              paciente: p,
              aoTocar: () => _abrir(Rotas.paciente(p.id), paciente: p),
            ),
        ],
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.controlador, required this.campoBusca});

  final ControladorListaPacientes controlador;
  final TextEditingController campoBusca;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.md,
        Espacos.md,
        Espacos.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: campoBusca,
            onChanged: controlador.definirBusca,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Buscar por nome, telefone ou e-mail',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controlador.busca.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        campoBusca.clear();
                        controlador.definirBusca('');
                      },
                    ),
            ),
          ),
          if (controlador.quantidadeInativos > 0) ...[
            const SizedBox(height: Espacos.sm),
            FilterChip(
              label: Text(
                'Mostrar inativos (${controlador.quantidadeInativos})',
              ),
              selected: controlador.mostrarInativos,
              onSelected: controlador.alternarInativos,
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemPaciente extends StatelessWidget {
  const _ItemPaciente({required this.paciente, required this.aoTocar});

  final Paciente paciente;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final contato = [
      Formatadores.telefone(paciente.telefone),
      ?paciente.email,
    ].join(' · ');

    return ListTile(
      onTap: aoTocar,
      minVerticalPadding: Espacos.sm,
      leading: CircleAvatar(
        backgroundColor: paciente.ativo
            ? esquema.primaryContainer
            : esquema.surfaceContainerHighest,
        child: Text(Formatadores.iniciais(paciente.nome), semanticsLabel: ''),
      ),
      title: Text(paciente.nome),
      subtitle: Text(contato, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: paciente.ativo
          ? const Icon(Icons.chevron_right)
          : const Chip(label: Text('Inativo')),
    );
  }
}
