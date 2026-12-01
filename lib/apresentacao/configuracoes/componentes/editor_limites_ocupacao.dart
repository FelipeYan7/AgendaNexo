import 'package:material_ui/material_ui.dart';

import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../nucleo/tema/espacos.dart';

/// Ajuste dos três limites percentuais que separam os níveis de ocupação.
/// Cada controle é limitado pelos vizinhos, então a ordem
/// baixa < moderada < alta é sempre respeitada.
class EditorLimitesOcupacao extends StatelessWidget {
  const EditorLimitesOcupacao({
    super.key,
    required this.limites,
    required this.aoAlterar,
  });

  final LimitesOcupacao limites;
  final ValueChanged<LimitesOcupacao> aoAlterar;

  @override
  Widget build(BuildContext context) {
    final l = limites;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Limite(
          rotulo: 'Moderada a partir de',
          valor: l.baixa,
          minimo: 1,
          maximo: l.moderada - 1,
          aoAlterar: (v) => aoAlterar(
            LimitesOcupacao(baixa: v, moderada: l.moderada, alta: l.alta),
          ),
        ),
        _Limite(
          rotulo: 'Alta a partir de',
          valor: l.moderada,
          minimo: l.baixa + 1,
          maximo: l.alta - 1,
          aoAlterar: (v) => aoAlterar(
            LimitesOcupacao(baixa: l.baixa, moderada: v, alta: l.alta),
          ),
        ),
        _Limite(
          rotulo: 'Lotada a partir de',
          valor: l.alta,
          minimo: l.moderada + 1,
          maximo: 100,
          aoAlterar: (v) => aoAlterar(
            LimitesOcupacao(baixa: l.baixa, moderada: l.moderada, alta: v),
          ),
        ),
        const SizedBox(height: Espacos.sm),
        Text(
          'Baixa: até ${l.baixa - 1}% · Moderada: ${l.baixa}–${l.moderada - 1}% · '
          'Alta: ${l.moderada}–${l.alta - 1}% · Lotada: ${l.alta}% ou mais',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Limite extends StatelessWidget {
  const _Limite({
    required this.rotulo,
    required this.valor,
    required this.minimo,
    required this.maximo,
    required this.aoAlterar,
  });

  final String rotulo;
  final int valor;
  final int minimo;
  final int maximo;
  final ValueChanged<int> aoAlterar;

  @override
  Widget build(BuildContext context) {
    // Sem folga entre os vizinhos, o controle fica fixo (desabilitado).
    final ajustavel = maximo > minimo;
    return Row(
      children: [
        SizedBox(width: 150, child: Text(rotulo)),
        Expanded(
          child: Slider(
            value: valor.toDouble(),
            min: minimo.toDouble(),
            max: ajustavel ? maximo.toDouble() : minimo.toDouble() + 1,
            divisions: ajustavel ? maximo - minimo : 1,
            label: '$valor%',
            semanticFormatterCallback: (v) => '$rotulo ${v.round()}%',
            onChanged: ajustavel ? (v) => aoAlterar(v.round()) : null,
          ),
        ),
        SizedBox(width: 48, child: Text('$valor%', textAlign: TextAlign.end)),
      ],
    );
  }
}
