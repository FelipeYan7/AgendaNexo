/// Configuração da agenda do psicólogo: jornada de atendimento, limites das
/// cores de ocupação, localidade (feriados regionais) e fuso horário.
///
/// As mesmas regras de validação existem no banco (constraints e triggers de
/// `configuracoes_agenda`); o banco é a autoridade.
library;

import 'jornada.dart';
import 'limites_ocupacao.dart';

/// Unidades da federação (siglas), iguais à constraint do banco.
const ufsBrasil = [
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', //
  'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', //
  'SP', 'SE', 'TO',
];

/// Fusos horários do Brasil (nomes IANA), com a região para exibição.
const fusosBrasil = {
  'America/Sao_Paulo': 'Brasília (SP, RJ, MG, Sul, GO, DF, BA, Nordeste...)',
  'America/Manaus': 'Amazonas (Manaus)',
  'America/Cuiaba': 'Mato Grosso (Cuiabá)',
  'America/Campo_Grande': 'Mato Grosso do Sul (Campo Grande)',
  'America/Porto_Velho': 'Rondônia (Porto Velho)',
  'America/Boa_Vista': 'Roraima (Boa Vista)',
  'America/Rio_Branco': 'Acre (Rio Branco)',
  'America/Noronha': 'Fernando de Noronha',
};

class ConfiguracaoAgenda {
  const ConfiguracaoAgenda({
    required this.jornada,
    this.limites = LimitesOcupacao.padrao,
    this.uf,
    this.municipio,
    this.fuso = 'America/Sao_Paulo',
    this.feriadosIndisponiveis = true,
  });

  final JornadaSemanal jornada;
  final LimitesOcupacao limites;
  final String? uf;
  final String? municipio;
  final String fuso;

  /// Feriados contam como dia sem atendimento no cálculo da capacidade (não
  /// impedem agendar).
  final bool feriadosIndisponiveis;

  static final padrao = ConfiguracaoAgenda(jornada: JornadaSemanal.padrao);

  static const colunas =
      'jornada, limite_baixa, limite_moderada, limite_alta, uf, municipio, '
      'fuso, feriados_indisponiveis';

  /// Primeira regra violada ou `null` se a configuração é válida.
  String? validar() {
    final erroJornada = jornada.validar();
    if (erroJornada != null) return erroJornada;
    final erroLimites = limites.validar();
    if (erroLimites != null) return erroLimites;
    if (uf != null && !ufsBrasil.contains(uf)) return 'UF inválida.';
    final m = municipio;
    if (m != null && (m.trim().length < 2 || m.trim().length > 100)) {
      return 'O município deve ter entre 2 e 100 caracteres.';
    }
    if (!fusosBrasil.containsKey(fuso)) return 'Fuso horário inválido.';
    return null;
  }

  ConfiguracaoAgenda copiarCom({
    JornadaSemanal? jornada,
    LimitesOcupacao? limites,
    String? Function()? uf,
    String? Function()? municipio,
    String? fuso,
    bool? feriadosIndisponiveis,
  }) => ConfiguracaoAgenda(
    jornada: jornada ?? this.jornada,
    limites: limites ?? this.limites,
    uf: uf != null ? uf() : this.uf,
    municipio: municipio != null ? municipio() : this.municipio,
    fuso: fuso ?? this.fuso,
    feriadosIndisponiveis: feriadosIndisponiveis ?? this.feriadosIndisponiveis,
  );

  factory ConfiguracaoAgenda.deMapa(Map<String, dynamic> mapa) =>
      ConfiguracaoAgenda(
        jornada: JornadaSemanal.deMapa(mapa['jornada'] as Map<String, dynamic>),
        limites: LimitesOcupacao(
          baixa: mapa['limite_baixa'] as int,
          moderada: mapa['limite_moderada'] as int,
          alta: mapa['limite_alta'] as int,
        ),
        uf: mapa['uf'] as String?,
        municipio: mapa['municipio'] as String?,
        fuso: mapa['fuso'] as String,
        feriadosIndisponiveis: mapa['feriados_indisponiveis'] as bool,
      );

  Map<String, dynamic> paraMapa() => {
    'jornada': jornada.paraMapa(),
    'limite_baixa': limites.baixa,
    'limite_moderada': limites.moderada,
    'limite_alta': limites.alta,
    'uf': uf,
    'municipio': municipio?.trim(),
    'fuso': fuso,
    'feriados_indisponiveis': feriadosIndisponiveis,
  };

  @override
  bool operator ==(Object other) =>
      other is ConfiguracaoAgenda &&
      other.jornada == jornada &&
      other.limites == limites &&
      other.uf == uf &&
      other.municipio == municipio &&
      other.fuso == fuso &&
      other.feriadosIndisponiveis == feriadosIndisponiveis;

  @override
  int get hashCode =>
      Object.hash(jornada, limites, uf, municipio, fuso, feriadosIndisponiveis);
}
