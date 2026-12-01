import '../calendario/feriados.dart';

/// Abrangência de um feriado cadastrado pelo psicólogo (coluna
/// `abrangencia` de `feriados_personalizados`).
enum AbrangenciaFeriado {
  estadual('Estadual'),
  municipal('Municipal'),
  pessoal('Folga pessoal');

  const AbrangenciaFeriado(this.rotulo);
  final String rotulo;

  static AbrangenciaFeriado deBanco(String valor) =>
      values.firstWhere((a) => a.name == valor);

  TipoFeriado get tipo => switch (this) {
    AbrangenciaFeriado.estadual => TipoFeriado.estadual,
    AbrangenciaFeriado.municipal => TipoFeriado.municipal,
    AbrangenciaFeriado.pessoal => TipoFeriado.pessoal,
  };
}

/// Feriado cadastrado pelo psicólogo: anual (todo ano em [dia]/[mes]) ou
/// numa [data] específica. As mesmas regras existem no banco.
class FeriadoPersonalizado {
  const FeriadoPersonalizado({
    required this.id,
    required this.nome,
    required this.abrangencia,
    this.data,
    this.dia,
    this.mes,
  });

  final String id;
  final String nome;
  final AbrangenciaFeriado abrangencia;

  /// Data única (feriado que não se repete).
  final DateTime? data;

  /// Dia e mês de um feriado que se repete todo ano.
  final int? dia;
  final int? mes;

  bool get anual => data == null;

  static const colunas = 'id, nome, abrangencia, data, dia, mes';

  /// O feriado no [ano] informado, ou `null` se não ocorre nele (data única
  /// de outro ano, ou 29/02 em ano não bissexto).
  Feriado? ocorrenciaEm(int ano) {
    final unica = data;
    if (unica != null) {
      return unica.year == ano
          ? Feriado(data: unica, nome: nome, tipo: abrangencia.tipo)
          : null;
    }
    final d = DateTime(ano, mes!, dia!);
    // DateTime normaliza datas inexistentes (29/02 → 01/03): descarta.
    if (d.month != mes) return null;
    return Feriado(data: d, nome: nome, tipo: abrangencia.tipo);
  }

  factory FeriadoPersonalizado.deMapa(Map<String, dynamic> mapa) {
    final data = mapa['data'] as String?;
    return FeriadoPersonalizado(
      id: mapa['id'] as String,
      nome: mapa['nome'] as String,
      abrangencia: AbrangenciaFeriado.deBanco(mapa['abrangencia'] as String),
      data: data == null ? null : DateTime.parse(data),
      dia: mapa['dia'] as int?,
      mes: mapa['mes'] as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FeriadoPersonalizado &&
      other.id == id &&
      other.nome == nome &&
      other.abrangencia == abrangencia &&
      other.data == data &&
      other.dia == dia &&
      other.mes == mes;

  @override
  int get hashCode => Object.hash(id, nome, abrangencia, data, dia, mes);
}

/// Dados editáveis de um feriado personalizado: anual ([dia]/[mes]) ou
/// em [data] única — nunca os dois.
class DadosFeriado {
  DadosFeriado.anual({
    required String nome,
    required this.abrangencia,
    required int this.dia,
    required int this.mes,
  }) : nome = nome.trim(),
       data = null;

  DadosFeriado.unico({
    required String nome,
    required this.abrangencia,
    required DateTime data,
  }) : nome = nome.trim(),
       data = DateTime(data.year, data.month, data.day),
       dia = null,
       mes = null;

  final String nome;
  final AbrangenciaFeriado abrangencia;
  final DateTime? data;
  final int? dia;
  final int? mes;

  /// Máximo de dias de cada mês (fevereiro com 29: o feriado anual de 29/02
  /// só ocorre em anos bissextos). Mesma regra da constraint do banco.
  static int diasNoMes(int mes) => switch (mes) {
    2 => 29,
    4 || 6 || 9 || 11 => 30,
    _ => 31,
  };

  String? validar() {
    if (nome.length < 2 || nome.length > 80) {
      return 'O nome deve ter entre 2 e 80 caracteres.';
    }
    final m = mes;
    final d = dia;
    if (data == null &&
        (m == null ||
            d == null ||
            m < 1 ||
            m > 12 ||
            d < 1 ||
            d > diasNoMes(m))) {
      return 'Data inválida.';
    }
    return null;
  }

  Map<String, dynamic> paraMapa() => {
    'nome': nome,
    'abrangencia': abrangencia.name,
    'data': data == null
        ? null
        : '${data!.year.toString().padLeft(4, '0')}-'
              '${data!.month.toString().padLeft(2, '0')}-'
              '${data!.day.toString().padLeft(2, '0')}',
    'dia': dia,
    'mes': mes,
  };
}
