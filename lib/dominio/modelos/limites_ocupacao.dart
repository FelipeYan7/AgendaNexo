/// Limites das cores de ocupação da agenda (configuráveis pelo psicólogo).
/// As mesmas regras existem no banco (constraint de `configuracoes_agenda`).
library;

/// Limites percentuais da ocupação do dia (minutos agendados ÷ capacidade)
/// que separam as faixas de cor da agenda: abaixo de [baixa], ocupação
/// baixa; abaixo de [moderada], moderada; abaixo de [alta], alta; a partir
/// de [alta], lotada.
/// Faixa de ocupação de um dia, da mais livre à lotada.
enum NivelOcupacao {
  baixa('Baixa'),
  moderada('Moderada'),
  alta('Alta'),
  lotada('Lotada');

  const NivelOcupacao(this.rotulo);
  final String rotulo;
}

class LimitesOcupacao {
  const LimitesOcupacao({
    required this.baixa,
    required this.moderada,
    required this.alta,
  });

  final int baixa;
  final int moderada;
  final int alta;

  static const padrao = LimitesOcupacao(baixa: 40, moderada: 75, alta: 100);

  /// Faixa do [percentual] (pode passar de 100 se houver mais minutos
  /// agendados que a capacidade). Usa o valor arredondado, o mesmo que a
  /// tela mostra: 39,8% aparece como "40%" e fica na faixa de 40%.
  NivelOcupacao nivelPara(double percentual) {
    final p = percentual.roundToDouble();
    if (p < baixa) return NivelOcupacao.baixa;
    if (p < moderada) return NivelOcupacao.moderada;
    if (p < alta) return NivelOcupacao.alta;
    return NivelOcupacao.lotada;
  }

  String? validar() {
    for (final v in [baixa, moderada, alta]) {
      if (v < 1 || v > 100) return 'Os limites devem ficar entre 1% e 100%.';
    }
    if (!(baixa < moderada && moderada < alta)) {
      return 'Os limites devem ser crescentes (baixa < moderada < alta).';
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is LimitesOcupacao &&
      other.baixa == baixa &&
      other.moderada == moderada &&
      other.alta == alta;

  @override
  int get hashCode => Object.hash(baixa, moderada, alta);
}
