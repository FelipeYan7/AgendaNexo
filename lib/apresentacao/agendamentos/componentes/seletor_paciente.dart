import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../aplicativo/rotas.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/espacos.dart';
import '../../../dominio/modelos/paciente.dart';

/// Abre uma folha inferior para escolher o paciente, com busca e opção de
/// cadastrar um novo (que volta já selecionado).
Future<Paciente?> escolherPaciente(
  BuildContext context,
  List<Paciente> pacientes,
) {
  return showModalBottomSheet<Paciente>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SeletorPaciente(pacientes: pacientes),
  );
}

class _SeletorPaciente extends StatefulWidget {
  const _SeletorPaciente({required this.pacientes});

  final List<Paciente> pacientes;

  @override
  State<_SeletorPaciente> createState() => _SeletorPacienteState();
}

class _SeletorPacienteState extends State<_SeletorPaciente> {
  String _busca = '';

  List<Paciente> get _filtrados => [
    for (final p in widget.pacientes)
      if (p.correspondeABusca(_busca)) p,
  ];

  Future<void> _cadastrarNovo() async {
    final navegador = Navigator.of(context);
    final novo = await context.push<Object>(Rotas.novoPaciente);
    if (novo is Paciente) navegador.pop(novo);
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _filtrados;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espacos.md),
            child: TextField(
              autofocus: widget.pacientes.length > 8,
              onChanged: (v) => setState(() => _busca = v),
              decoration: const InputDecoration(
                labelText: 'Buscar paciente',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_add_alt_1),
            title: const Text('Cadastrar novo paciente'),
            onTap: _cadastrarNovo,
          ),
          const Divider(height: 1),
          Expanded(
            child: filtrados.isEmpty
                ? const Center(child: Text('Nenhum paciente encontrado.'))
                : ListView.builder(
                    itemCount: filtrados.length,
                    itemBuilder: (_, i) {
                      final p = filtrados[i];
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            Formatadores.iniciais(p.nome),
                            semanticsLabel: '',
                          ),
                        ),
                        title: Text(p.nome),
                        subtitle: Text(Formatadores.telefone(p.telefone)),
                        onTap: () => Navigator.pop(context, p),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
