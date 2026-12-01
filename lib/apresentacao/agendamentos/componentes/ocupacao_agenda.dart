import 'package:material_ui/material_ui.dart';

import '../../../dominio/calendario/ocupacao.dart';
import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Cor de cada faixa de ocupação.
Color corDaOcupacao(NivelOcupacao nivel) => switch (nivel) {
  NivelOcupacao.baixa => CoresAplicativo.ocupacaoBaixa,
  NivelOcupacao.moderada => CoresAplicativo.ocupacaoModerada,
  NivelOcupacao.alta => CoresAplicativo.ocupacaoAlta,
  NivelOcupacao.lotada => CoresAplicativo.ocupacaoLotada,
};

/// Marcador sob o número do dia: a cor indica a faixa de ocupação.
class MarcadorOcupacao extends StatelessWidget {
  const MarcadorOcupacao({super.key, required this.cor});

  final Color cor;

  @override
  Widget build(BuildContext context) => Positioned(
    bottom: 1,
    child: Container(
      width: 18,
      height: 5,
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(3),
      ),
    ),
  );
}

/// Resumo da ocupação do dia selecionado, em texto (a cor nunca é a única
/// informação).
class ResumoOcupacao extends StatelessWidget {
  const ResumoOcupacao({
    super.key,
    required this.ocupacao,
    required this.limites,
  });

  final OcupacaoDia ocupacao;
  final LimitesOcupacao limites;

  static String _duracao(int minutos) =>
      minutos == 0 ? '0 min' : Formatadores.duracao(minutos);

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodyMedium;
    final nivel = ocupacao.nivel(limites);
    final percentual = ocupacao.percentual;
    final motivo = ocupacao.motivoSemCapacidade;

    final String texto;
    if (percentual != null) {
      texto =
          'Ocupação ${Formatadores.percentual(percentual)} · ${nivel!.rotulo} '
          '(${_duracao(ocupacao.minutosAgendados)} de '
          '${_duracao(ocupacao.capacidadeMinutos)})';
    } else if (ocupacao.minutosAgendados > 0) {
      texto =
          '${motivo!.rotulo} · ${_duracao(ocupacao.minutosAgendados)} '
          'agendados fora da jornada';
    } else {
      texto = motivo!.rotulo;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(texto, style: estilo),
          if (percentual != null) ...[
            const SizedBox(height: Espacos.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (percentual / 100).clamp(0, 1),
                minHeight: 6,
                color: corDaOcupacao(nivel!),
                backgroundColor: CoresAplicativo.borda,
                semanticsLabel: 'Ocupação do dia',
                semanticsValue: Formatadores.percentual(percentual),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
