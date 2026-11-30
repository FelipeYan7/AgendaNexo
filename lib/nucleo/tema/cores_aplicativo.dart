import 'package:material_ui/material_ui.dart';

/// Paleta fria do AgendaNexo (RNF01): azul, azul-esverdeado e cinza claro.
///
/// Os contrastes de texto sobre [fundo] e [superficie] atendem ao nível AA
/// da WCAG para texto normal.
abstract final class CoresAplicativo {
  /// Azul principal: ações primárias, destaques e app bar.
  static const primaria = Color(0xFF1F5A85);

  /// Azul-esverdeado: ações secundárias e indicadores positivos.
  static const secundaria = Color(0xFF2A7F7F);

  /// Cinza-azulado muito claro: fundo das telas.
  static const fundo = Color(0xFFF3F6F9);

  /// Superfície de cards, campos e folhas.
  static const superficie = Color(0xFFFFFFFF);

  static const texto = Color(0xFF17283A);
  static const textoSecundario = Color(0xFF52606D);
  static const borda = Color(0xFFD5DEE7);

  static const sucesso = Color(0xFF2E7D5B);
  static const alerta = Color(0xFF9A6700);
  static const erro = Color(0xFFB3261E);
}
