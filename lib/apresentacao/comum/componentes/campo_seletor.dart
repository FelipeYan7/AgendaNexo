import 'package:material_ui/material_ui.dart';

import '../../../nucleo/tema/espacos.dart';

/// Campo somente leitura, com o visual dos campos de formulário, que abre um
/// seletor ao ser tocado (paciente, data, horário). Sem [valor], mostra
/// [vazio] em cor secundária.
class CampoSeletor extends StatelessWidget {
  const CampoSeletor({
    super.key,
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
    this.valor,
    this.detalhe,
    this.vazio = '',
  });

  final String rotulo;
  final IconData icone;
  final String? valor;

  /// Informação complementar exibida após o valor (ex.: telefone).
  final String? detalhe;
  final String vazio;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = [?valor, ?detalhe].join(' · ');
    return Semantics(
      button: true,
      label: '$rotulo: ${valor ?? vazio}',
      excludeSemantics: true,
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(Raios.md),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: rotulo,
            prefixIcon: Icon(icone),
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: Text(
            texto.isEmpty ? vazio : texto,
            style: TextStyle(
              color: valor == null ? esquema.onSurfaceVariant : null,
            ),
          ),
        ),
      ),
    );
  }
}
