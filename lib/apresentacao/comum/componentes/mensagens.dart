import 'package:material_ui/material_ui.dart';

import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Feedback rápido de sucesso/erro via SnackBar.
abstract final class Mensagens {
  static void sucesso(BuildContext context, String texto) => _mostrar(
    context,
    texto,
    CoresAplicativo.sucesso,
    Icons.check_circle_outline,
  );

  static void erro(BuildContext context, String texto) =>
      _mostrar(context, texto, CoresAplicativo.erro, Icons.error_outline);

  static void _mostrar(
    BuildContext context,
    String texto,
    Color cor,
    IconData icone,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: cor,
          content: Row(
            children: [
              Icon(icone, color: Colors.white),
              const SizedBox(width: Espacos.sm),
              Expanded(child: Text(texto)),
            ],
          ),
        ),
      );
  }
}

/// Caixa de erro exibida dentro de formulários (persistente, diferente do
/// SnackBar), anunciada para leitores de tela.
class CaixaErro extends StatelessWidget {
  const CaixaErro(this.mensagem, {super.key});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Espacos.md),
        decoration: BoxDecoration(
          color: CoresAplicativo.erro.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Raios.md),
          border: Border.all(
            color: CoresAplicativo.erro.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: CoresAplicativo.erro),
            const SizedBox(width: Espacos.sm),
            Expanded(
              child: Text(
                mensagem,
                style: const TextStyle(
                  color: CoresAplicativo.erro,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
