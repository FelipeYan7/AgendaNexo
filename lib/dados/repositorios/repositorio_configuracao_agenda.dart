import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/modelos/configuracao_agenda.dart';
import '../../nucleo/resultado.dart';
import '../servicos/erros_supabase.dart';

/// Configuração da agenda do psicólogo logado (uma por psicólogo, isolada
/// pela RLS). As regras de validação também existem no banco.
abstract class RepositorioConfiguracaoAgenda {
  /// Configuração salva ou, se o psicólogo nunca salvou, a padrão.
  Future<Resultado<ConfiguracaoAgenda>> buscar();

  Future<Resultado<ConfiguracaoAgenda>> salvar(ConfiguracaoAgenda configuracao);
}

class RepositorioConfiguracaoAgendaSupabase
    implements RepositorioConfiguracaoAgenda {
  RepositorioConfiguracaoAgendaSupabase(this._cliente);

  final SupabaseClient _cliente;

  SupabaseQueryBuilder get _tabela => _cliente.from('configuracoes_agenda');

  static ErroAplicativo? _traduzir(Object erro) =>
      erro is PostgrestException && erro.code == '23514'
      ? const ErroAplicativo(
          TipoErro.dadosInvalidos,
          'Configuração inválida. Revise os horários, os limites e a '
          'localidade.',
        )
      : null;

  @override
  Future<Resultado<ConfiguracaoAgenda>> buscar() =>
      executarComTratamento(() async {
        final linha = await _tabela
            .select(ConfiguracaoAgenda.colunas)
            .maybeSingle();
        return linha == null
            ? ConfiguracaoAgenda.padrao
            : ConfiguracaoAgenda.deMapa(linha);
      });

  /// Upsert pela chave `psicologo_id` (preenchida pelo banco com
  /// `auth.uid()`): cria na primeira vez e atualiza depois, numa única
  /// operação atômica.
  @override
  Future<Resultado<ConfiguracaoAgenda>> salvar(
    ConfiguracaoAgenda configuracao,
  ) => executarComTratamento(() async {
    final linha = await _tabela
        .upsert(configuracao.paraMapa(), onConflict: 'psicologo_id')
        .select(ConfiguracaoAgenda.colunas)
        .single();
    return ConfiguracaoAgenda.deMapa(linha);
  }, traduzirEspecifico: _traduzir);
}
