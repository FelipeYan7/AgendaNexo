import 'package:material_ui/material_ui.dart';

/// Botão de ação principal com estado de carregamento.
///
/// Enquanto [carregando] for verdadeiro, o botão fica desabilitado e mostra
/// um indicador, evitando envios duplicados.
class BotaoPrimario extends StatelessWidget {
  const BotaoPrimario({
    super.key,
    required this.rotulo,
    required this.aoPressionar,
    this.carregando = false,
    this.icone,
  });

  final String rotulo;
  final VoidCallback? aoPressionar;
  final bool carregando;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final conteudo = carregando
        ? const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          )
        : Text(rotulo);

    return Semantics(
      button: true,
      label: carregando ? '$rotulo, carregando' : null,
      child: icone == null || carregando
          ? FilledButton(
              onPressed: carregando ? null : aoPressionar,
              child: conteudo,
            )
          : FilledButton.icon(
              onPressed: aoPressionar,
              icon: Icon(icone),
              label: conteudo,
            ),
    );
  }
}
