import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../aplicativo/rotas.dart';
import '../../nucleo/formatadores.dart';
import '../../nucleo/tema/cores_aplicativo.dart';
import '../../nucleo/tema/espacos.dart';
import '../../dados/repositorios/repositorio_agendamento.dart';
import '../../dados/repositorios/repositorio_sincronizacao.dart';
import '../../dominio/modelos/agendamento.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/material_legado.dart';
import '../comum/componentes/mensagens.dart';
import 'componentes/confirmar_exclusao.dart';
import 'componentes/aviso_sincronizacao.dart';
import 'componentes/item_agendamento.dart';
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
                    _calendario(context),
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

  Widget _calendario(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final hoje = DateTime.now();
    // table_calendar ainda depende do Material antigo (ver MaterialLegado).
    return MaterialLegado(
      child: TableCalendar<Agendamento>(
        locale: 'pt_BR',
        firstDay: DateTime(hoje.year - 2),
        lastDay: DateTime(hoje.year + 3, 12, 31),
        focusedDay: _controlador.mesFocado,
        selectedDayPredicate: (d) => isSameDay(d, _controlador.diaSelecionado),
        calendarFormat: _formato,
        availableCalendarFormats: const {
          CalendarFormat.month: 'Mês',
          CalendarFormat.week: 'Semana',
        },
        onFormatChanged: (f) => setState(() => _formato = f),
        startingDayOfWeek: StartingDayOfWeek.sunday,
        // Marcadores: atendimentos não cancelados do dia.
        eventLoader: (d) => _controlador
            .doDia(d)
            .where((a) => a.status != StatusAgendamento.cancelado)
            .toList(),
        onDaySelected: (dia, _) => _controlador.selecionarDia(dia),
        onPageChanged: _controlador.mudarMes,
        headerStyle: const HeaderStyle(titleCentered: true),
        calendarStyle: CalendarStyle(
          markersMaxCount: 3,
          markerDecoration: const BoxDecoration(
            color: CoresAplicativo.secundaria,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: esquema.primaryContainer,
            shape: BoxShape.circle,
          ),
          todayTextStyle: TextStyle(color: esquema.onPrimaryContainer),
          selectedDecoration: const BoxDecoration(
            color: CoresAplicativo.primaria,
            shape: BoxShape.circle,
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
