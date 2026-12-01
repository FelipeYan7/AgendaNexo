import 'package:material_ui/material_ui.dart';

import '../../../dominio/calendario/resumo_indicadores.dart';
import '../../../dominio/modelos/agendamento.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Atendimentos por situação: barras horizontais (uma série só, sem
/// legenda) com o número ao lado.
class GraficoSituacoes extends StatelessWidget {
  const GraficoSituacoes({super.key, required this.resumo});

  final ResumoIndicadores resumo;

  @override
  Widget build(BuildContext context) {
    final r = resumo;
    final textos = Theme.of(context).textTheme;
    final maior = StatusAgendamento.values
        .map(r.quantidade)
        .fold(0, (m, v) => v > m ? v : m);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espacos.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Atendimentos por situação', style: textos.titleMedium),
            const SizedBox(height: Espacos.sm),
            for (final s in StatusAgendamento.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Espacos.xs),
                child: Row(
                  children: [
                    SizedBox(width: 92, child: Text(s.rotulo)),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: maior == 0 ? 0 : r.quantidade(s) / maior,
                          minHeight: 12,
                          color: CoresAplicativo.primaria,
                          backgroundColor: CoresAplicativo.fundo,
                          semanticsLabel: s.rotulo,
                          semanticsValue: '${r.quantidade(s)}',
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${r.quantidade(s)}',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
