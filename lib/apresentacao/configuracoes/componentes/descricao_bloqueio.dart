import '../../../nucleo/formatadores.dart';

bool _meiaNoite(DateTime d) =>
    d.hour == 0 && d.minute == 0 && d.second == 0 && d.millisecond == 0;

bool _mesmoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Texto do período de um bloqueio (fim exclusivo):
/// "ter., 08/12/2026 · dia inteiro", "ter., 08/12/2026 a qui., 10/12/2026",
/// "ter., 08/12/2026, 08:00 – 12:00" ou com data e hora nas duas pontas.
String descreverPeriodoBloqueio(DateTime inicio, DateTime fim) {
  if (_meiaNoite(inicio) && _meiaNoite(fim)) {
    final ultimo = fim.subtract(const Duration(days: 1));
    return _mesmoDia(inicio, ultimo)
        ? '${Formatadores.data(inicio)} · dia inteiro'
        : '${Formatadores.data(inicio)} a ${Formatadores.data(ultimo)}';
  }
  if (_mesmoDia(inicio, fim)) {
    return '${Formatadores.data(inicio)}, ${Formatadores.intervalo(inicio, fim)}';
  }
  return '${Formatadores.data(inicio)} ${Formatadores.hora(inicio)} a '
      '${Formatadores.data(fim)} ${Formatadores.hora(fim)}';
}

/// "1 atendimento marcado..." / "3 atendimentos marcados...".
String avisoAtendimentosMantidos(int quantidade) => quantidade == 1
    ? '1 atendimento marcado neste período (mantido)'
    : '$quantidade atendimentos marcados neste período (mantidos)';
