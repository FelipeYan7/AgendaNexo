import 'package:material_ui/material_ui.dart';

import '../../../nucleo/tema/cores_aplicativo.dart';

/// Pede confirmação antes de uma ação relevante (sair, excluir, desconectar).
/// Devolve `true` só se o usuário tocar em [acao]; fechar o diálogo ou tocar
/// em "Cancelar" devolve `false`. Com [destrutiva], o botão fica vermelho.
Future<bool> confirmarAcao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String acao,
  bool destrutiva = false,
}) async {
  final confirmou = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destrutiva
              ? FilledButton.styleFrom(backgroundColor: CoresAplicativo.erro)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(acao),
        ),
      ],
    ),
  );
  return confirmou == true;
}
