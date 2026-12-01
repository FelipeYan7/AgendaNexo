import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Uma barra: rótulo do eixo, valor, cor e texto completo (dica e tabela).
class ItemGrafico {
  const ItemGrafico({
    required this.rotulo,
    required this.valor,
    required this.texto,
    this.cor = CoresAplicativo.primaria,
  });

  final String rotulo;
  final double valor;
  final String texto;
  final Color cor;
}

/// Gráfico de barras verticais com dica ao tocar e "Ver em tabela" (o
/// gráfico nunca é a única forma de ler os dados).
class GraficoBarras extends StatelessWidget {
  const GraficoBarras({
    super.key,
    required this.titulo,
    required this.descricao,
    required this.itens,
    this.maximo,
    this.rotuloACada = 1,
    this.sufixoEixo = '',
    this.legenda,
  });

  final String titulo;

  /// Resumo em texto para leitores de tela.
  final String descricao;
  final List<ItemGrafico> itens;

  /// Topo do eixo; padrão = maior valor.
  final double? maximo;

  /// Mostra o rótulo do eixo a cada N barras (ex.: dias do mês).
  final int rotuloACada;
  final String sufixoEixo;
  final Widget? legenda;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final maior = itens.fold<double>(0, (m, i) => i.valor > m ? i.valor : m);
    final topo = (maximo ?? maior) <= 0 ? 1.0 : (maximo ?? maior);
    final largura = itens.length > 12 ? 7.0 : 18.0;
    final eixo = textos.bodySmall?.copyWith(
      color: CoresAplicativo.textoSecundario,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espacos.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: textos.titleMedium),
            if (legenda case final legenda?) ...[
              const SizedBox(height: Espacos.sm),
              legenda,
            ],
            const SizedBox(height: Espacos.md),
            Semantics(
              label: descricao,
              excludeSemantics: true,
              child: SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    maxY: topo,
                    minY: 0,
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      horizontalInterval: topo / 2,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: CoresAplicativo.borda,
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          interval: topo / 2,
                          getTitlesWidget: (valor, meta) => SideTitleWidget(
                            meta: meta,
                            child: Text(
                              '${valor.round()}$sufixoEixo',
                              style: eixo,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          getTitlesWidget: (valor, meta) {
                            final i = valor.toInt();
                            final mostrar =
                                i >= 0 &&
                                i < itens.length &&
                                (i % rotuloACada == 0 || i == itens.length - 1);
                            return SideTitleWidget(
                              meta: meta,
                              child: Text(
                                mostrar ? itens[i].rotulo : '',
                                style: eixo,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => CoresAplicativo.texto,
                        maxContentWidth: 180,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItem: (grupo, _, _, _) => BarTooltipItem(
                          itens[grupo.x].texto,
                          const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < itens.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: itens[i].valor > topo
                                  ? topo
                                  : itens[i].valor,
                              color: itens[i].cor,
                              width: largura,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Ver em tabela', style: textos.bodyMedium),
              children: [
                for (final item in itens)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(item.texto, style: textos.bodySmall),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
