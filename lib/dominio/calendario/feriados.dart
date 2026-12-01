/// Feriados do calendário do psicólogo: nacionais (calculados) e os
/// cadastrados por ele (estaduais, municipais e pessoais).
///
/// Fonte dos nacionais: calendário federal (ex.: Portaria MGI nº 11.460/2025,
/// para 2026). Pontos facultativos incluídos só os de alcance geral (Carnaval,
/// Quarta-feira de Cinzas, Corpus Christi); os específicos de servidores
/// federais (Dia do Servidor, vésperas de Natal e Ano-Novo) ficam de fora.
library;

import 'dart:collection';

import '../modelos/feriado_personalizado.dart';

enum TipoFeriado {
  nacional('Feriado nacional'),
  facultativo('Ponto facultativo'),
  estadual('Feriado estadual'),
  municipal('Feriado municipal'),
  pessoal('Folga pessoal');

  const TipoFeriado(this.rotulo);
  final String rotulo;
}

class Feriado {
  const Feriado({required this.data, required this.nome, required this.tipo});

  /// Só a data (hora 00:00, fuso do aparelho).
  final DateTime data;
  final String nome;
  final TipoFeriado tipo;

  /// Conta como dia sem atendimento no cálculo da ocupação (quando o
  /// psicólogo marcou "Não atendo em feriados"). Ponto facultativo não conta.
  bool get diaIndisponivel => tipo != TipoFeriado.facultativo;

  @override
  bool operator ==(Object other) =>
      other is Feriado &&
      other.data == data &&
      other.nome == nome &&
      other.tipo == tipo;

  @override
  int get hashCode => Object.hash(data, nome, tipo);

  @override
  String toString() => '$nome (${tipo.rotulo})';
}

abstract final class CalendarioFeriados {
  /// Domingo de Páscoa no calendário gregoriano (algoritmo de
  /// Meeus/Jones/Butcher).
  static DateTime pascoa(int ano) {
    final a = ano % 19;
    final b = ano ~/ 100;
    final c = ano % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final mes = (h + l - 7 * m + 114) ~/ 31;
    final dia = (h + l - 7 * m + 114) % 31 + 1;
    return DateTime(ano, mes, dia);
  }

  /// Feriados nacionais e pontos facultativos gerais do [ano], em ordem.
  static List<Feriado> nacionais(int ano) {
    final p = pascoa(ano);
    // Dias relativos à Páscoa; DateTime(ano, mes, dia + n) normaliza o mês.
    DateTime antesDaPascoa(int dias) => DateTime(p.year, p.month, p.day - dias);

    Feriado nacional(int mes, int dia, String nome) => Feriado(
      data: DateTime(ano, mes, dia),
      nome: nome,
      tipo: TipoFeriado.nacional,
    );
    Feriado facultativo(DateTime data, String nome) =>
        Feriado(data: data, nome: nome, tipo: TipoFeriado.facultativo);

    return [
      nacional(1, 1, 'Confraternização Universal'),
      facultativo(antesDaPascoa(48), 'Carnaval'),
      facultativo(antesDaPascoa(47), 'Carnaval'),
      facultativo(antesDaPascoa(46), 'Quarta-feira de Cinzas'),
      Feriado(
        data: antesDaPascoa(2),
        nome: 'Paixão de Cristo',
        tipo: TipoFeriado.nacional,
      ),
      nacional(4, 21, 'Tiradentes'),
      nacional(5, 1, 'Dia do Trabalho'),
      facultativo(antesDaPascoa(-60), 'Corpus Christi'),
      nacional(9, 7, 'Independência do Brasil'),
      nacional(10, 12, 'Nossa Senhora Aparecida'),
      nacional(11, 2, 'Finados'),
      nacional(11, 15, 'Proclamação da República'),
      // Feriado nacional desde 2024 (Lei nº 14.759/2023).
      if (ano >= 2024)
        nacional(11, 20, 'Dia Nacional de Zumbi e da Consciência Negra'),
      nacional(12, 25, 'Natal'),
    ];
  }

  /// Todos os feriados (nacionais + [personalizados]) entre [de] e [ate],
  /// inclusive, agrupados pela data e em ordem cronológica. Um dia pode ter
  /// mais de um feriado.
  static Map<DateTime, List<Feriado>> noPeriodo(
    DateTime de,
    DateTime ate,
    List<FeriadoPersonalizado> personalizados,
  ) {
    final inicio = DateTime(de.year, de.month, de.day);
    final fim = DateTime(ate.year, ate.month, ate.day);
    // Ordenado pela data, para listagens em ordem cronológica.
    final resultado = SplayTreeMap<DateTime, List<Feriado>>();
    for (var ano = inicio.year; ano <= fim.year; ano++) {
      final doAno = [
        ...nacionais(ano),
        for (final p in personalizados) ?p.ocorrenciaEm(ano),
      ];
      for (final f in doAno) {
        if (f.data.isBefore(inicio) || f.data.isAfter(fim)) continue;
        resultado.putIfAbsent(f.data, () => []).add(f);
      }
    }
    return resultado;
  }
}
