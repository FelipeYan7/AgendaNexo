import 'package:material_ui/material_ui.dart';

import '../../../dominio/calendario/feriados.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';
import 'ocupacao_agenda.dart';

/// Legenda das marcações do calendário da agenda. Com [ocupacao], o
/// marcador de atendimentos é colorido pela faixa de ocupação do dia.
class LegendaAgenda extends StatelessWidget {
  const LegendaAgenda({super.key, this.ocupacao = false});

  final bool ocupacao;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodySmall;
    Widget item(Widget simbolo, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        simbolo,
        const SizedBox(width: Espacos.xs),
        Text(texto, style: estilo),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
      child: Wrap(
        spacing: Espacos.md,
        runSpacing: Espacos.xs,
        children: [
          item(
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: CoresAplicativo.feriado, width: 1.5),
              ),
            ),
            'Feriado',
          ),
          item(
            Text(
              '15',
              style: estilo?.copyWith(
                color: CoresAplicativo.fimDeSemana,
                fontWeight: FontWeight.w600,
              ),
            ),
            'Fim de semana',
          ),
          item(
            Container(
              width: 18,
              height: 14,
              decoration: BoxDecoration(
                color: CoresAplicativo.bloqueio,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            'Bloqueio',
          ),
          item(
            Container(
              width: 18,
              height: 14,
              decoration: BoxDecoration(
                border: Border.all(color: CoresAplicativo.textoSecundario),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            'Bloqueio parcial',
          ),
          if (ocupacao)
            for (final nivel in NivelOcupacao.values)
              item(
                _barra(corDaOcupacao(nivel)),
                'Ocupação ${nivel.rotulo.toLowerCase()}',
              )
          else
            item(_barra(CoresAplicativo.secundaria), 'Atendimentos'),
        ],
      ),
    );
  }

  static Widget _barra(Color cor) => Container(
    width: 18,
    height: 5,
    decoration: BoxDecoration(
      color: cor,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

/// Identificação dos feriados do dia selecionado (só informativo: não
/// impede atendimentos).
class FeriadosDoDia extends StatelessWidget {
  const FeriadosDoDia({super.key, required this.feriados});

  final List<Feriado> feriados;

  @override
  Widget build(BuildContext context) {
    if (feriados.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
      child: Wrap(
        spacing: Espacos.sm,
        runSpacing: Espacos.xs,
        children: [
          for (final f in feriados)
            Chip(
              avatar: const Icon(
                Icons.flag_outlined,
                size: 18,
                color: CoresAplicativo.feriado,
                semanticLabel: 'Feriado',
              ),
              label: Text('${f.nome} · ${f.tipo.rotulo}'),
            ),
        ],
      ),
    );
  }
}

/// Bloqueios que afetam o dia selecionado: o horário (ou "dia inteiro") e
/// a descrição.
class BloqueiosDoDia extends StatelessWidget {
  const BloqueiosDoDia({super.key, required this.dia, required this.bloqueios});

  final DateTime dia;
  final List<BloqueioAgenda> bloqueios;

  @override
  Widget build(BuildContext context) {
    if (bloqueios.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
      child: Wrap(
        spacing: Espacos.sm,
        runSpacing: Espacos.xs,
        children: [
          for (final b in bloqueios)
            Chip(
              backgroundColor: CoresAplicativo.bloqueio,
              avatar: const Icon(
                Icons.block,
                size: 18,
                semanticLabel: 'Bloqueio',
              ),
              label: Text(
                [
                  'Bloqueado',
                  if (b.cobreDiaInteiro(dia))
                    'dia inteiro'
                  else if (b.trechoNoDia(dia) case final t?)
                    Formatadores.intervalo(t.inicio, t.fim),
                  ?b.motivo,
                ].join(' · '),
              ),
            ),
        ],
      ),
    );
  }
}
