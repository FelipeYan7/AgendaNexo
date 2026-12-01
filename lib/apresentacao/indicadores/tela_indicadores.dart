import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../dados/repositorios/repositorio_bloqueios.dart';
import '../../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../../dados/repositorios/repositorio_feriados.dart';
import '../../dados/repositorios/repositorio_indicadores.dart';
import '../../dominio/calendario/resumo_indicadores.dart';
import '../../dominio/modelos/jornada.dart';
import '../../dominio/modelos/limites_ocupacao.dart';
import '../../nucleo/formatadores.dart';
import '../../nucleo/tema/cores_aplicativo.dart';
import '../../nucleo/tema/espacos.dart';
import '../agendamentos/componentes/ocupacao_agenda.dart';
import '../comum/componentes/estado_vazio.dart';
import 'componentes/cartoes_indicadores.dart';
import 'componentes/grafico_situacoes.dart';
import 'componentes/grafico_barras.dart';
import 'controladores/controlador_indicadores.dart';

/// Indicadores da agenda (RF03): números e gráficos do mês, com dados
/// reais do Supabase agregados no banco. Nenhum dado de paciente aparece.
class TelaIndicadores extends StatefulWidget {
  const TelaIndicadores({super.key});

  @override
  State<TelaIndicadores> createState() => _TelaIndicadoresState();
}

class _TelaIndicadoresState extends State<TelaIndicadores> {
  late final _controlador = ControladorIndicadores(
    indicadores: context.read<RepositorioIndicadores>(),
    configuracao: context.read<RepositorioConfiguracaoAgenda>(),
    feriados: context.read<RepositorioFeriados>(),
    bloqueios: context.read<RepositorioBloqueios>(),
  )..carregar();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Indicadores')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListenableBuilder(
              listenable: _controlador,
              builder: (context, _) => _corpo(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _seletorMes(BuildContext context) {
    final texto = DateFormat("MMMM 'de' y", 'pt_BR').format(_controlador.mes);
    return Row(
      children: [
        IconButton(
          tooltip: 'Mês anterior',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _controlador.mudarMes(-1),
        ),
        Expanded(
          child: Text(
            texto[0].toUpperCase() + texto.substring(1),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Próximo mês',
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _controlador.mudarMes(1),
        ),
      ],
    );
  }

  Widget _aviso(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: Espacos.sm),
    child: Text(texto, style: const TextStyle(color: CoresAplicativo.alerta)),
  );

  Widget _corpo(BuildContext context) {
    final resumo = _controlador.resumo;
    final textos = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(Espacos.lg),
      children: [
        _seletorMes(context),
        if (_controlador.carregando) const LinearProgressIndicator(),
        const SizedBox(height: Espacos.md),
        if (_controlador.erro case final erro? when resumo == null)
          EstadoVazio(
            icone: Icons.cloud_off_outlined,
            titulo: 'Não foi possível carregar os indicadores',
            mensagem: erro.mensagem,
            acao: 'Tentar novamente',
            aoAgir: _controlador.carregar,
          )
        else if (resumo != null) ...[
          if (_controlador.ocupacaoIndisponivel)
            _aviso(
              'Não foi possível carregar a configuração da agenda; a '
              'ocupação não está sendo exibida.',
            )
          else if (_controlador.ocupacaoAproximada)
            _aviso(
              'Não foi possível carregar seus feriados ou bloqueios; a '
              'ocupação pode estar aproximada.',
            ),
          if (resumo.total == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Espacos.md),
              child: Text(
                'Nenhum atendimento neste mês.',
                style: textos.bodyMedium,
              ),
            ),
          CartoesIndicadores(resumo: resumo, limites: _controlador.limites),
          const SizedBox(height: Espacos.md),
          ..._graficos(resumo, _controlador.limites),
          const SizedBox(height: Espacos.md),
          Text(
            'Somente números agregados da sua agenda: nenhum dado de '
            'paciente é exibido. Atendimentos cancelados não contam na '
            'ocupação.',
            style: textos.bodySmall,
          ),
        ],
      ],
    );
  }

  List<Widget> _graficos(ResumoIndicadores r, LimitesOcupacao? limites) {
    final graficos = <Widget>[];
    // Mês sem atendimentos: só os números (zerados), sem gráficos vazios.
    if (r.total == 0) return const [];
    if (r.dias.isNotEmpty && limites != null) {
      final itens = [for (final d in r.dias) _itemOcupacao(d, limites)];
      graficos.add(
        GraficoBarras(
          titulo: 'Ocupação por dia',
          descricao:
              'Ocupação por dia do mês. Ocupação do mês: '
              '${r.ocupacao == null ? 'sem capacidade' : Formatadores.percentual(r.ocupacao!)}.',
          itens: itens,
          maximo: 100,
          sufixoEixo: '%',
          rotuloACada: 5,
          legenda: Wrap(
            spacing: Espacos.md,
            runSpacing: Espacos.xs,
            children: [
              for (final nivel in NivelOcupacao.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: corDaOcupacao(nivel),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: Espacos.xs),
                    Text(
                      nivel.rotulo,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    }
    graficos.add(GraficoSituacoes(resumo: r));
    if (r.naoCancelados > 0) {
      graficos.add(
        GraficoBarras(
          titulo: 'Atendimentos por dia da semana',
          descricao: [
            for (final d in DiaSemana.todos)
              '${DiaSemana.nome(d)}: ${r.porDiaSemana[d] ?? 0}',
          ].join(', '),
          itens: [
            for (final d in DiaSemana.todos)
              ItemGrafico(
                rotulo: DiaSemana.nome(d).substring(0, 3),
                valor: (r.porDiaSemana[d] ?? 0).toDouble(),
                texto: '${DiaSemana.nome(d)}: ${r.porDiaSemana[d] ?? 0}',
              ),
          ],
        ),
      );
    }
    if (r.porHora.isNotEmpty) {
      final horas = r.porHora.keys.toList()..sort();
      final de = horas.first;
      final ate = horas.last;
      graficos.add(
        GraficoBarras(
          titulo: 'Horário de início',
          descricao: [for (final h in horas) '$h h: ${r.porHora[h]}']
              .join(', '),
          itens: [
            for (var h = de; h <= ate; h++)
              ItemGrafico(
                rotulo: '$h',
                valor: (r.porHora[h] ?? 0).toDouble(),
                texto: '$h h: ${r.porHora[h] ?? 0} atendimentos',
                cor: CoresAplicativo.secundaria,
              ),
          ],
        ),
      );
    }
    return [
      for (final g in graficos) ...[g, const SizedBox(height: Espacos.md)],
    ];
  }

  ItemGrafico _itemOcupacao(OcupacaoDoDia d, LimitesOcupacao limites) {
    final o = d.ocupacao;
    final nivel = o.nivel(limites);
    final p = o.percentual;
    final data = Formatadores.data(d.dia);
    final String texto;
    if (p != null) {
      texto =
          '$data: ${Formatadores.percentual(p)} '
          '(${nivel!.rotulo.toLowerCase()})';
    } else if (o.minutosAgendados > 0) {
      texto = '$data: atendimentos fora da jornada';
    } else {
      texto = '$data: ${o.motivoSemCapacidade!.rotulo.toLowerCase()}';
    }
    return ItemGrafico(
      rotulo: '${d.dia.day}',
      valor: p ?? (o.minutosAgendados > 0 ? 100 : 0),
      texto: texto,
      cor: nivel == null ? CoresAplicativo.borda : corDaOcupacao(nivel),
    );
  }
}
