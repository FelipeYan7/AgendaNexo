import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../aplicativo/rotas.dart';
import '../../nucleo/formatadores.dart';
import '../../nucleo/tema/cores_aplicativo.dart';
import '../../nucleo/tema/espacos.dart';
import '../../dados/repositorios/repositorio_agendamento.dart';
import '../../dados/repositorios/repositorio_bloqueios.dart';
import '../../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../../dados/repositorios/repositorio_feriados.dart';
import '../../dados/repositorios/repositorio_sincronizacao.dart';
import '../../dominio/modelos/agendamento.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/mensagens.dart';
import 'componentes/confirmar_exclusao.dart';
import 'componentes/aviso_sincronizacao.dart';
import 'componentes/calendario_agenda.dart';
import 'componentes/item_agendamento.dart';
import 'componentes/legenda_agenda.dart';
import 'componentes/ocupacao_agenda.dart';
import 'controladores/controlador_agenda.dart';

/// Tela de agenda (Tela 3): calendário mensal; ao tocar num dia, lista os
/// agendamentos dele (RF11), com edição e exclusão (RF12).
class TelaAgenda extends StatefulWidget {
  const TelaAgenda({super.key});

  @override
  State<TelaAgenda> createState() => _TelaAgendaState();
}

class _TelaAgendaState extends State<TelaAgenda> {
  late final _controlador = ControladorAgenda(
    context.read<RepositorioAgendamento>(),
    feriados: context.read<RepositorioFeriados>(),
    bloqueios: context.read<RepositorioBloqueios>(),
    configuracao: context.read<RepositorioConfiguracaoAgenda>(),
  )..carregar();
  CalendarFormat _formato = CalendarFormat.month;
  late final RepositorioSincronizacao _sinc = context
      .read<RepositorioSincronizacao>();
  late int _rodadas = _sinc.rodadas;

  @override
  void initState() {
    super.initState();
    _sinc.addListener(_aoSincronizar);
  }

  /// Ao fim de cada sincronização, recarrega para mostrar os novos status.
  void _aoSincronizar() {
    if (_sinc.rodadas == _rodadas) return;
    _rodadas = _sinc.rodadas;
    _controlador.carregar();
  }

  @override
  void dispose() {
    _sinc.removeListener(_aoSincronizar);
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _abrir(String rota, {Object? extra}) async {
    final mudou = await context.push<bool>(rota, extra: extra);
    if (mudou == true) await _controlador.carregar();
  }

  Future<void> _aoEscolher(Agendamento a, AcaoItem acao) async {
    switch (acao) {
      case AcaoItem.editar:
        await _abrir(Rotas.agendamento(a.id), extra: a);
      case AcaoItem.excluir:
        if (!await confirmarExclusao(context, a)) return;
        final ok = await _controlador.excluir(a);
        if (!mounted) return;
        if (ok) {
          _sinc.sincronizar();
          Mensagens.sucesso(context, 'Agendamento excluído.');
        } else {
          Mensagens.erro(context, _controlador.erroAcao!.mensagem);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          IconButton(
            tooltip: 'Ir para hoje',
            icon: const Icon(Icons.today),
            onPressed: () {
              _controlador.selecionarDia(DateTime.now());
              _controlador.carregar();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            _abrir(Rotas.novoAgendamento, extra: _controlador.diaSelecionado),
        icon: const Icon(Icons.add),
        label: const Text('Novo agendamento'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _controlador,
              builder: (context, _) => RefreshIndicator(
                onRefresh: _controlador.carregar,
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    const AvisoSincronizacao(),
                    CalendarioAgenda(
                      controlador: _controlador,
                      formato: _formato,
                      aoMudarFormato: (f) => setState(() => _formato = f),
                    ),
                    LegendaAgenda(ocupacao: _controlador.limites != null),
                    if (_controlador.carregando)
                      const LinearProgressIndicator(),
                    const Divider(height: 1),
                    ..._listaDoDia(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _listaDoDia(BuildContext context) {
    final titulo = Padding(
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.md,
        Espacos.md,
        Espacos.sm,
      ),
      child: Text(
        Formatadores.diaPorExtenso(_controlador.diaSelecionado),
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );

    if (_controlador.erro != null && !_controlador.carregou) {
      return [
        EstadoVazio(
          icone: Icons.cloud_off_outlined,
          titulo: 'Não foi possível carregar a agenda',
          mensagem: _controlador.erro!.mensagem,
          acao: 'Tentar novamente',
          aoAgir: _controlador.carregar,
        ),
      ];
    }
    final itens = _controlador.doDiaSelecionado;
    return [
      titulo,
      if ((_controlador.ocupacaoDoDiaSelecionado, _controlador.limites) case (
        final ocupacao?,
        final limites?,
      ))
        ResumoOcupacao(ocupacao: ocupacao, limites: limites),
      if (_controlador.ocupacaoIndisponivel)
        const Padding(
          padding: EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
          child: Text(
            'Não foi possível carregar a configuração da agenda; a ocupação '
            'não está sendo exibida.',
            style: TextStyle(color: CoresAplicativo.alerta),
          ),
        ),
      FeriadosDoDia(feriados: _controlador.feriadosDoDiaSelecionado),
      BloqueiosDoDia(
        dia: _controlador.diaSelecionado,
        bloqueios: _controlador.bloqueiosDoDiaSelecionado,
      ),
      if (_controlador.bloqueiosIncompletos)
        const Padding(
          padding: EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
          child: Text(
            'Não foi possível carregar os bloqueios da agenda.',
            style: TextStyle(color: CoresAplicativo.alerta),
          ),
        ),
      if (_controlador.feriadosIncompletos)
        const Padding(
          padding: EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.sm),
          child: Text(
            'Não foi possível carregar seus feriados cadastrados; '
            'exibindo só os nacionais.',
            style: TextStyle(color: CoresAplicativo.alerta),
          ),
        ),
      if (_controlador.erro != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Espacos.md),
          child: Text(
            _controlador.erro!.mensagem,
            style: const TextStyle(color: CoresAplicativo.erro),
          ),
        ),
      if (itens.isEmpty && _controlador.carregou)
        const Padding(
          padding: EdgeInsets.all(Espacos.lg),
          child: Text(
            'Nenhum atendimento neste dia.',
            textAlign: TextAlign.center,
          ),
        ),
      for (final a in itens)
        ItemAgendamento(agendamento: a, aoEscolher: (x) => _aoEscolher(a, x)),
    ];
  }
}
