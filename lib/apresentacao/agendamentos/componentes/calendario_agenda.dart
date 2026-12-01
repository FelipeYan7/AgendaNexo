import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../dominio/modelos/agendamento.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../comum/componentes/material_legado.dart';
import '../controladores/controlador_agenda.dart';
import 'ocupacao_agenda.dart';

/// Calendário da agenda: feriados (contorno), fins de semana (negrito),
/// bloqueios (fundo cinza ou contorno) e ocupação (barra colorida sob
/// o número dos dias com atendimento).
class CalendarioAgenda extends StatelessWidget {
  const CalendarioAgenda({
    super.key,
    required this.controlador,
    required this.formato,
    required this.aoMudarFormato,
  });

  final ControladorAgenda controlador;
  final CalendarFormat formato;
  final ValueChanged<CalendarFormat> aoMudarFormato;

  Color _corDoDia(DateTime dia) {
    final limites = controlador.limites;
    final nivel = limites == null
        ? null
        : controlador.ocupacaoDo(dia)?.nivel(limites);
    return nivel == null ? CoresAplicativo.secundaria : corDaOcupacao(nivel);
  }

  /// Fundo atrás do número: preenchido para o dia todo bloqueado; só o
  /// contorno para bloqueio de algumas horas.
  Widget? _fundoBloqueio(DateTime dia) {
    final bloqueios = controlador.bloqueiosDo(dia);
    if (bloqueios.isEmpty) return null;
    final inteiro = bloqueios.any((b) => b.cobreDiaInteiro(dia));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      child: Container(
        decoration: BoxDecoration(
          color: inteiro ? CoresAplicativo.bloqueio : null,
          border: inteiro
              ? null
              : Border.all(color: CoresAplicativo.textoSecundario),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  /// Na visão semanal, os dias de outro mês aparecem como os demais (o
  /// padrão do calendário os deixa apagados, como se estivessem fora).
  Widget? _diaDeOutroMes(BuildContext context, DateTime dia) {
    if (formato != CalendarFormat.week) return null;
    final fimDeSemana = dia.weekday >= DateTime.saturday;
    return Center(
      child: Text(
        '${dia.day}',
        style: fimDeSemana
            ? const TextStyle(
                color: CoresAplicativo.fimDeSemana,
                fontWeight: FontWeight.w600,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final hoje = DateTime.now();
    // table_calendar ainda depende do Material antigo (ver MaterialLegado).
    return MaterialLegado(
      child: TableCalendar<Agendamento>(
        locale: 'pt_BR',
        firstDay: DateTime(hoje.year - 2),
        lastDay: DateTime(hoje.year + 3, 12, 31),
        focusedDay: controlador.mesFocado,
        selectedDayPredicate: (d) => isSameDay(d, controlador.diaSelecionado),
        calendarFormat: formato,
        availableCalendarFormats: const {
          CalendarFormat.month: 'Mês',
          CalendarFormat.week: 'Semana',
        },
        onFormatChanged: aoMudarFormato,
        startingDayOfWeek: StartingDayOfWeek.sunday,
        // Feriados: só identificação visual; não bloqueiam atendimentos.
        holidayPredicate: (d) => controlador.feriadosDo(d).isNotEmpty,
        calendarBuilders: CalendarBuilders(
          rangeHighlightBuilder: (context, dia, _) => _fundoBloqueio(dia),
          outsideBuilder: (context, dia, _) => _diaDeOutroMes(context, dia),
          // Marcador único por dia, na cor da faixa de ocupação.
          markerBuilder: (context, dia, eventos) =>
              eventos.isEmpty ? null : MarcadorOcupacao(cor: _corDoDia(dia)),
        ),
        // Dias com atendimentos não cancelados recebem o marcador.
        eventLoader: (d) => controlador
            .doDia(d)
            .where((a) => a.status != StatusAgendamento.cancelado)
            .toList(),
        onDaySelected: (dia, _) => controlador.selecionarDia(dia),
        onPageChanged: controlador.mudarMes,
        headerStyle: const HeaderStyle(titleCentered: true),
        calendarStyle: CalendarStyle(
          weekendTextStyle: const TextStyle(
            color: CoresAplicativo.fimDeSemana,
            fontWeight: FontWeight.w600,
          ),
          holidayTextStyle: const TextStyle(color: CoresAplicativo.feriado),
          holidayDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: CoresAplicativo.feriado, width: 1.5),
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
}
