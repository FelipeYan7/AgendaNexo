// Único ponto do app que importa o Material antigo. Pacotes que ainda não
// migraram para `package:material_ui` (ex.: table_calendar) usam InkWell do
// Material antigo, que exige um `Material` antigo como ancestral; o
// Scaffold do material_ui é de outra biblioteca e não serve. Remover quando
// essas dependências migrarem para o material_ui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legado;
import 'package:flutter/widgets.dart';

/// Superfície transparente do Material antigo para widgets de pacotes
/// legados. Não desenha nada; só satisfaz o requisito de ancestral.
class MaterialLegado extends StatelessWidget {
  const MaterialLegado({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      legado.Material(type: legado.MaterialType.transparency, child: child);
}
