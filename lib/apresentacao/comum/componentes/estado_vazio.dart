import 'package:material_ui/material_ui.dart';

import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Mensagem centralizada para listas vazias ou falhas de carregamento, com
/// uma ação opcional (ex.: "Tentar novamente").
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    required this.mensagem,
    this.acao,
    this.aoAgir,
  });

  final IconData icone;
  final String titulo;
  final String mensagem;
  final String? acao;
  final VoidCallback? aoAgir;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Espacos.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 56, color: CoresAplicativo.textoSecundario),
            const SizedBox(height: Espacos.md),
            Text(
              titulo,
              style: textos.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Espacos.sm),
            Text(
              mensagem,
              style: textos.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (acao != null && aoAgir != null) ...[
              const SizedBox(height: Espacos.lg),
              FilledButton.tonal(onPressed: aoAgir, child: Text(acao!)),
            ],
          ],
        ),
      ),
    );
  }
}
