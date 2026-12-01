/// Período em que o psicólogo não atende (férias, congresso...). Pode
/// cobrir dias inteiros ou só algumas horas. O fim é exclusivo.
///
/// O banco recusa atendimentos novos, movidos ou reativados dentro de um
/// bloqueio; os que já existiam no período são mantidos.
class BloqueioAgenda {
  const BloqueioAgenda({
    required this.id,
    required this.inicio,
    required this.fim,
    this.motivo,
  });

  final String id;
  final DateTime inicio;
  final DateTime fim;

  /// Descrição curta e opcional. Nada clínico.
  final String? motivo;

  static const colunas = 'id, inicio, fim, motivo';

  static bool _meiaNoite(DateTime d) =>
      d.hour == 0 && d.minute == 0 && d.second == 0 && d.millisecond == 0;

  /// Começa e termina à meia-noite (um ou mais dias inteiros).
  bool get diaInteiro => _meiaNoite(inicio) && _meiaNoite(fim);

  /// Último dia coberto (o fim é exclusivo).
  DateTime get ultimoDia {
    final f = fim.subtract(const Duration(microseconds: 1));
    return DateTime(f.year, f.month, f.day);
  }

  /// Verdadeiro se o bloqueio tem alguma parte no intervalo [de, ate).
  bool sobrepoe(DateTime de, DateTime ate) =>
      inicio.isBefore(ate) && de.isBefore(fim);

  /// Parte do bloqueio dentro do [dia], ou `null` se não o afeta.
  ({DateTime inicio, DateTime fim})? trechoNoDia(DateTime dia) {
    final comeco = DateTime(dia.year, dia.month, dia.day);
    final fimDoDia = DateTime(dia.year, dia.month, dia.day + 1);
    if (!sobrepoe(comeco, fimDoDia)) return null;
    return (
      inicio: inicio.isAfter(comeco) ? inicio : comeco,
      fim: fim.isBefore(fimDoDia) ? fim : fimDoDia,
    );
  }

  /// O [dia] inteiro está bloqueado.
  bool cobreDiaInteiro(DateTime dia) {
    final t = trechoNoDia(dia);
    return t != null &&
        t.inicio == DateTime(dia.year, dia.month, dia.day) &&
        t.fim == DateTime(dia.year, dia.month, dia.day + 1);
  }

  factory BloqueioAgenda.deMapa(Map<String, dynamic> mapa) => BloqueioAgenda(
    id: mapa['id'] as String,
    inicio: DateTime.parse(mapa['inicio'] as String).toLocal(),
    fim: DateTime.parse(mapa['fim'] as String).toLocal(),
    motivo: mapa['motivo'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is BloqueioAgenda &&
      other.id == id &&
      other.inicio == inicio &&
      other.fim == fim &&
      other.motivo == motivo;

  @override
  int get hashCode => Object.hash(id, inicio, fim, motivo);
}

/// Dados editáveis de um bloqueio. Mesmas regras do banco.
class DadosBloqueio {
  DadosBloqueio({required this.inicio, required this.fim, String? motivo})
    : motivo = (motivo == null || motivo.trim().isEmpty) ? null : motivo.trim();

  /// Do início do [primeiro] dia ao fim do [ultimo] (inclusive).
  factory DadosBloqueio.diasInteiros({
    required DateTime primeiro,
    required DateTime ultimo,
    String? motivo,
  }) => DadosBloqueio(
    inicio: DateTime(primeiro.year, primeiro.month, primeiro.day),
    fim: DateTime(ultimo.year, ultimo.month, ultimo.day + 1),
    motivo: motivo,
  );

  static const tamanhoMaximoMotivo = 80;
  static const duracaoMaxima = Duration(days: 366);

  final DateTime inicio;
  final DateTime fim;
  final String? motivo;

  String? validar() {
    if (!fim.isAfter(inicio)) return 'O fim precisa ser depois do início.';
    if (fim.difference(inicio) > duracaoMaxima) {
      return 'Um bloqueio pode ter no máximo 366 dias.';
    }
    if ((motivo?.length ?? 0) > tamanhoMaximoMotivo) {
      return 'A descrição deve ter até $tamanhoMaximoMotivo caracteres.';
    }
    return null;
  }

  Map<String, dynamic> paraMapa() => {
    'inicio': inicio.toUtc().toIso8601String(),
    'fim': fim.toUtc().toIso8601String(),
    'motivo': motivo,
  };
}
