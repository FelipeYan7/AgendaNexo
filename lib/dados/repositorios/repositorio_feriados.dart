import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/modelos/feriado_personalizado.dart';
import '../../nucleo/resultado.dart';
import '../servicos/erros_supabase.dart';

/// Feriados cadastrados pelo psicólogo logado (estaduais, municipais e
/// folgas pessoais), isolados pela RLS. Os nacionais são calculados no app
/// (`CalendarioFeriados`) e não passam por aqui.
abstract class RepositorioFeriados {
  /// Em ordem: anuais por mês/dia, depois os de data única.
  Future<Resultado<List<FeriadoPersonalizado>>> listar();

  Future<Resultado<FeriadoPersonalizado>> criar(DadosFeriado dados);

  Future<Resultado<FeriadoPersonalizado>> atualizar(
    String id,
    DadosFeriado dados,
  );

  Future<Resultado<void>> excluir(String id);
}

class RepositorioFeriadosSupabase implements RepositorioFeriados {
  RepositorioFeriadosSupabase(this._cliente);

  final SupabaseClient _cliente;

  SupabaseQueryBuilder get _tabela => _cliente.from('feriados_personalizados');

  static const _naoEncontrado = RegistroNaoEncontrado(
    ErroAplicativo(
      TipoErro.naoEncontrado,
      'Feriado não encontrado. Ele pode ter sido excluído.',
    ),
  );

  static ErroAplicativo? _traduzir(Object erro) {
    if (erro is! PostgrestException) return null;
    return switch (erro.code) {
      // Índices únicos por psicólogo (mesma data ou mesmo dia/mês anual).
      '23505' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Já existe um feriado cadastrado nesse dia.',
      ),
      '23514' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Feriado inválido. Revise o nome e a data.',
      ),
      _ => null,
    };
  }

  Future<Resultado<T>> _executar<T>(Future<T> Function() operacao) =>
      executarComTratamento(operacao, traduzirEspecifico: _traduzir);

  Future<FeriadoPersonalizado> _unico(
    Future<List<Map<String, dynamic>>> consulta,
  ) async {
    final linhas = await consulta;
    if (linhas.isEmpty) throw _naoEncontrado;
    return FeriadoPersonalizado.deMapa(linhas.single);
  }

  @override
  Future<Resultado<List<FeriadoPersonalizado>>> listar() => _executar(() async {
    // O padrão do SDK é decrescente: ordem explícita.
    final linhas = await _tabela
        .select(FeriadoPersonalizado.colunas)
        .order('mes', ascending: true, nullsFirst: false)
        .order('dia', ascending: true, nullsFirst: false)
        .order('data', ascending: true, nullsFirst: false);
    return linhas.map(FeriadoPersonalizado.deMapa).toList();
  });

  @override
  Future<Resultado<FeriadoPersonalizado>> criar(DadosFeriado dados) =>
      _executar(
        () => _unico(
          _tabela.insert(dados.paraMapa()).select(FeriadoPersonalizado.colunas),
        ),
      );

  @override
  Future<Resultado<FeriadoPersonalizado>> atualizar(
    String id,
    DadosFeriado dados,
  ) => _executar(
    () => _unico(
      _tabela
          .update(dados.paraMapa())
          .eq('id', id)
          .select(FeriadoPersonalizado.colunas),
    ),
  );

  @override
  Future<Resultado<void>> excluir(String id) => _executar(() async {
    final removidos = await _tabela.delete().eq('id', id).select('id');
    if (removidos.isEmpty) throw _naoEncontrado;
  });
}
