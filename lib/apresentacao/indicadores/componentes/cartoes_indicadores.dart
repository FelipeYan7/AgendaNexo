import 'package:material_ui/material_ui.dart';

import '../../../dominio/calendario/resumo_indicadores.dart';
import '../../../dominio/modelos/agendamento.dart';
import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';
import '../../agendamentos/componentes/ocupacao_agenda.dart';

String _percentual(double? valor) =>
    valor == null ? '—' : Formatadores.percentual(valor);

String _horas(int minutos) =>
    minutos == 0 ? '0 h' : Formatadores.duracao(minutos);

/// Um número de destaque com rótulo e detalhe.
class CartaoIndicador extends StatelessWidget {
  const CartaoIndicador({
    super.key,
    required this.rotulo,
    required this.valor,
    this.detalhe,
    this.marcador,
    this.largura = 168,
  });

  /// Largura do cartão (calculada por [CartoesIndicadores] conforme a tela).
  final double largura;

  final String rotulo;
  final String valor;
  final String? detalhe;

  /// Cor de identificação opcional (ex.: faixa de ocupação).
  final Color? marcador;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return SizedBox(
      width: largura,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Espacos.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: textos.bodySmall),
              const SizedBox(height: Espacos.xs),
              Row(
                children: [
                  if (marcador case final cor?) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: cor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: Espacos.xs),
                  ],
                  Flexible(child: Text(valor, style: textos.headlineSmall)),
                ],
              ),
              if (detalhe case final detalhe?)
                Text(
                  detalhe,
                  style: textos.bodySmall?.copyWith(
                    color: CoresAplicativo.textoSecundario,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Os números principais do período.
class CartoesIndicadores extends StatelessWidget {
  const CartoesIndicadores({super.key, required this.resumo, this.limites});

  final ResumoIndicadores resumo;
  final LimitesOcupacao? limites;

  @override
  Widget build(BuildContext context) {
    final r = resumo;
    final ocupacao = r.ocupacao;
    final nivel = (ocupacao == null || limites == null)
        ? null
        : limites!.nivelPara(ocupacao);
    final hora = r.horarioMaisProcurado;
    return LayoutBuilder(
      builder: (context, restricoes) {
        // Pelo menos 2 por linha (celular); mais colunas em telas largas.
        const espaco = Espacos.sm;
        final colunas = ((restricoes.maxWidth + espaco) / (168 + espaco))
            .floor()
            .clamp(2, 4);
        final largura =
            (restricoes.maxWidth - espaco * (colunas - 1)) / colunas;
        return Wrap(
          spacing: Espacos.sm,
          runSpacing: Espacos.sm,
          children: [
            CartaoIndicador(
              largura: largura,
              rotulo: 'Atendimentos',
              valor: '${r.naoCancelados}',
              detalhe:
                  '${r.quantidade(StatusAgendamento.cancelado)} cancelados',
            ),
            CartaoIndicador(
              largura: largura,
              rotulo: 'Realizados',
              valor: '${r.quantidade(StatusAgendamento.realizado)}',
              detalhe: '${_horas(r.minutosRealizados)} atendidas',
            ),
            CartaoIndicador(
              largura: largura,
              rotulo: 'Comparecimento',
              valor: _percentual(r.taxaComparecimento),
              detalhe: '${r.quantidade(StatusAgendamento.falta)} faltas',
            ),
            CartaoIndicador(
              largura: largura,
              rotulo: 'Cancelamentos',
              valor: _percentual(r.taxaCancelamento),
              detalhe: 'do total marcado',
            ),
            if (r.dias.isNotEmpty)
              CartaoIndicador(
                largura: largura,
                rotulo: 'Ocupação do mês',
                valor: _percentual(ocupacao),
                marcador: nivel == null ? null : corDaOcupacao(nivel),
                detalhe: [
                  ?nivel?.rotulo,
                  '${_horas(r.minutosAgendados)} de ${_horas(r.capacidadeMinutos)}',
                ].join(' · '),
              ),
            CartaoIndicador(
              largura: largura,
              rotulo: 'Pacientes atendidos',
              valor: '${r.pacientesAtendidos}',
              detalhe: '${r.pacientesNovos} novos cadastros',
            ),
            CartaoIndicador(
              largura: largura,
              rotulo: 'Horário mais procurado',
              valor: hora == null ? '—' : '$hora h',
              detalhe: 'início dos atendimentos',
            ),
          ],
        );
      },
    );
  }
}
