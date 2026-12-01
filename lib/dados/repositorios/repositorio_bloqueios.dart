import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/modelos/bloqueio_agenda.dart';
import '../../nucleo/resultado.dart';
import '../servicos/erros_supabase.dart';

/// Bloqueios da agenda do psicólogo logado, isolados pela RLS.
abstract class RepositorioBloqueios {
  /// Em ordem de início. Com [de]/[ate], só os que têm parte no intervalo.
  Future<Resultado<List<BloqueioAgenda>>> listar({DateTime? de, DateTime? ate});

  Future<Resultado<BloqueioAgenda>> criar(DadosBloqueio dados);

  Future<Resultado<BloqueioAgenda>> atualizar(String id, DadosBloqueio dados);

  Future<Resultado<void>> excluir(String id);
}

class RepositorioBloqueiosSupabase implements RepositorioBloqueios {
  RepositorioBloqueiosSupabase(this._cliente);

  final SupabaseClient _cliente;

  SupabaseQueryBuilder get _tabela => _cliente.from('bloqueios_agenda');

  static const _naoEncontrado = RegistroNaoEncontrado(
    ErroAplicativo(
      TipoErro.naoEncontrado,
      'Bloqueio não encontrado. Ele pode ter sido excluído.',
    ),
  );

  static ErroAplicativo? _traduzir(Object erro) {
    if (erro is! PostgrestException) return null;
    return switch (erro.code) {
      // Constraint de exclusão bloqueios_agenda_sem_sobreposicao.
      '23P01' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Já existe um bloqueio nesse período. Edite o bloqueio existente.',
      ),
      '23514' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Bloqueio inválido. Revise o período e a descrição.',
      ),
      _ => null,
    };
  }

  Future<Resultado<T>> _executar<T>(Future<T> Function() operacao) =>
      executarComTratamento(operacao, traduzirEspecifico: _traduzir);

  Future<BloqueioAgenda> _unico(
    Future<List<Map<String, dynamic>>> consulta,
  ) async {
    final linhas = await consulta;
    if (linhas.isEmpty) throw _naoEncontrado;
    return BloqueioAgenda.deMapa(linhas.single);
  }

  @override
  Future<Resultado<List<BloqueioAgenda>>> listar({
    DateTime? de,
    DateTime? ate,
  }) => _executar(() async {
    var consulta = _tabela.select(BloqueioAgenda.colunas);
    if (ate != null) {
      consulta = consulta.lt('inicio', ate.toUtc().toIso8601String());
    }
    if (de != null) {
      consulta = consulta.gt('fim', de.toUtc().toIso8601String());
    }
    // O padrão do SDK é decrescente: ordem explícita.
    final linhas = await consulta.order('inicio', ascending: true);
    return linhas.map(BloqueioAgenda.deMapa).toList();
  });

  @override
  Future<Resultado<BloqueioAgenda>> criar(DadosBloqueio dados) => _executar(
    () =>
        _unico(_tabela.insert(dados.paraMapa()).select(BloqueioAgenda.colunas)),
  );

  @override
  Future<Resultado<BloqueioAgenda>> atualizar(String id, DadosBloqueio dados) =>
      _executar(
        () => _unico(
          _tabela
              .update(dados.paraMapa())
              .eq('id', id)
              .select(BloqueioAgenda.colunas),
        ),
      );

  @override
  Future<Resultado<void>> excluir(String id) => _executar(() async {
    final removidos = await _tabela.delete().eq('id', id).select('id');
    if (removidos.isEmpty) throw _naoEncontrado;
  });
}
