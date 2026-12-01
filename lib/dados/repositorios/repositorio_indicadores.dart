import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/modelos/indicadores_agenda.dart';
import '../../nucleo/resultado.dart';
import '../servicos/erros_supabase.dart';

/// Indicadores da agenda (RF03), agregados no banco pela função
/// `indicadores_agenda` (security invoker: respeita a RLS e não devolve
/// dados de pacientes).
abstract class RepositorioIndicadores {
  /// Totais de [de] a [ate], datas inclusive (máximo de 367 dias).
  Future<Resultado<IndicadoresAgenda>> buscar(DateTime de, DateTime ate);
}

class RepositorioIndicadoresSupabase implements RepositorioIndicadores {
  RepositorioIndicadoresSupabase(this._cliente);

  final SupabaseClient _cliente;

  static String _data(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static ErroAplicativo? _traduzir(Object erro) {
    if (erro is! PostgrestException) return null;
    return switch (erro.code) {
      '22023' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Período inválido para os indicadores.',
      ),
      _ => null,
    };
  }

  @override
  Future<Resultado<IndicadoresAgenda>> buscar(DateTime de, DateTime ate) =>
      executarComTratamento(() async {
        final resposta = await _cliente.rpc<dynamic>(
          'indicadores_agenda',
          params: {'p_de': _data(de), 'p_ate': _data(ate)},
        );
        return IndicadoresAgenda.deMapa(resposta as Map<String, dynamic>);
      }, traduzirEspecifico: _traduzir);
}
