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

  /// Marcação de feriados no calendário (contraste AA sobre branco).
  static const feriado = alerta;

  /// Números dos sábados e domingos no calendário.
  static const fimDeSemana = textoSecundario;

  /// Fundo dos dias com bloqueio no calendário (cinza-azulado, sem afetar
  /// o contraste dos números).
  static const bloqueio = Color(0xFFDCE3EA);

  /// Faixas de ocupação (agenda e indicadores): verde-água → azul → anil,
  /// e vermelho para lotada. Validadas para daltonismo (ΔE ≥ 15 entre
  /// vizinhas). A baixa tem contraste < 3:1 sobre branco, por isso a
  /// ocupação sempre vem também em texto (resumo, dica e tabela).
  static const ocupacaoBaixa = Color(0xFF45BBA0);
  static const ocupacaoModerada = Color(0xFF2F86C9);
  static const ocupacaoAlta = Color(0xFF3C43A3);
  static const ocupacaoLotada = Color(0xFFD23F2A);
}
