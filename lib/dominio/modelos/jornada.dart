/// Jornada de atendimento semanal do psicólogo. As mesmas regras de
/// validação existem no banco (função `jornada_valida`), que é a autoridade.
library;

/// Dias da semana no padrão ISO usado no banco: 1 = segunda ... 7 = domingo
/// (igual a [DateTime.weekday]).
abstract final class DiaSemana {
  static const todos = [1, 2, 3, 4, 5, 6, 7];

  static const _nomes = {
    1: 'Segunda-feira',
    2: 'Terça-feira',
    3: 'Quarta-feira',
    4: 'Quinta-feira',
    5: 'Sexta-feira',
    6: 'Sábado',
    7: 'Domingo',
  };

  static String nome(int dia) => _nomes[dia]!;

  static bool fimDeSemana(int dia) => dia == 6 || dia == 7;
}

/// Intervalo de atendimento dentro de um dia, em minutos desde 00:00.
/// O fim pode ser 1440 ("24:00", fim do dia).
class IntervaloJornada {
  const IntervaloJornada(this.inicio, this.fim);

  final int inicio;
  final int fim;

  int get duracao => fim - inicio;

  /// "08:30" → 510. Lança [FormatException] se o texto for inválido.
  static int minutosDe(String hora, {bool permitirFimDoDia = false}) {
    final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(hora);
    final h = m == null ? -1 : int.parse(m.group(1)!);
    final min = m == null ? -1 : int.parse(m.group(2)!);
    final fimDoDia = permitirFimDoDia && h == 24 && min == 0;
    if (!fimDoDia && (h < 0 || h > 23 || min < 0 || min > 59)) {
      throw FormatException('Horário inválido: $hora');
    }
    return h * 60 + min;
  }

  /// 510 → "08:30"; 1440 → "24:00".
  static String horaDe(int minutos) {
    final h = (minutos ~/ 60).toString().padLeft(2, '0');
    final m = (minutos % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  factory IntervaloJornada.deLista(List<dynamic> par) => IntervaloJornada(
    minutosDe(par[0] as String),
    minutosDe(par[1] as String, permitirFimDoDia: true),
  );

  List<String> paraLista() => [horaDe(inicio), horaDe(fim)];

  @override
  bool operator ==(Object other) =>
      other is IntervaloJornada && other.inicio == inicio && other.fim == fim;

  @override
  int get hashCode => Object.hash(inicio, fim);

  @override
  String toString() => '${horaDe(inicio)}–${horaDe(fim)}';
}

/// Horários de atendimento por dia da semana. Dia sem intervalos = sem
/// atendimento. Imutável: as alterações devolvem uma nova jornada.
class JornadaSemanal {
  JornadaSemanal(Map<int, List<IntervaloJornada>> dias)
    : _dias = {
        for (final d in DiaSemana.todos)
          d: List.unmodifiable(dias[d] ?? const <IntervaloJornada>[]),
      };

  final Map<int, List<IntervaloJornada>> _dias;

  static const maximoIntervalosPorDia = 6;

  /// Segunda a sexta, 08:00–12:00 e 13:00–18:00 (igual ao padrão do banco).
  static final padrao = JornadaSemanal({
    for (final d in [1, 2, 3, 4, 5])
      d: const [IntervaloJornada(480, 720), IntervaloJornada(780, 1080)],
  });

  List<IntervaloJornada> intervalosDo(int dia) => _dias[dia]!;

  bool atendeNo(int dia) => _dias[dia]!.isNotEmpty;

  /// Minutos de atendimento previstos no dia da semana.
  int minutosNo(int dia) =>
      _dias[dia]!.fold(0, (total, i) => total + i.duracao);

  int get minutosNaSemana =>
      DiaSemana.todos.fold(0, (total, d) => total + minutosNo(d));

  JornadaSemanal comIntervalos(int dia, List<IntervaloJornada> intervalos) =>
      JornadaSemanal({..._dias, dia: intervalos});

  /// Primeira regra violada, em texto para o usuário, ou `null` se válida.
  /// Mesmas regras da função `jornada_valida` do banco.
  String? validar() {
    for (final dia in DiaSemana.todos) {
      final intervalos = _dias[dia]!;
      final nome = DiaSemana.nome(dia);
      if (intervalos.length > maximoIntervalosPorDia) {
        return '$nome: no máximo $maximoIntervalosPorDia intervalos.';
      }
      int? fimAnterior;
      for (final i in intervalos) {
        if (i.inicio < 0 || i.inicio >= 1440 || i.fim > 1440) {
          return '$nome: horário fora do dia.';
        }
        if (i.inicio >= i.fim) {
          return '$nome: o início ($i) deve ser antes do fim.';
        }
        if (fimAnterior != null && i.inicio < fimAnterior) {
          return '$nome: os intervalos se sobrepõem ou estão fora de ordem.';
        }
        fimAnterior = i.fim;
      }
    }
    return null;
  }

  factory JornadaSemanal.deMapa(Map<String, dynamic> mapa) => JornadaSemanal({
    for (final MapEntry(:key, :value) in mapa.entries)
      int.parse(key): [
        for (final par in value as List<dynamic>)
          IntervaloJornada.deLista(par as List<dynamic>),
      ],
  });

  /// Todos os dias são gravados, inclusive os sem atendimento (lista vazia).
  Map<String, dynamic> paraMapa() => {
    for (final d in DiaSemana.todos)
      '$d': [for (final i in _dias[d]!) i.paraLista()],
  };

  @override
  bool operator ==(Object other) =>
      other is JornadaSemanal &&
      DiaSemana.todos.every((d) => _listasIguais(other._dias[d]!, _dias[d]!));

  @override
  int get hashCode =>
      Object.hashAll([for (final d in DiaSemana.todos) ..._dias[d]!]);

  static bool _listasIguais(
    List<IntervaloJornada> a,
    List<IntervaloJornada> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
