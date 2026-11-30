import 'package:supabase_flutter/supabase_flutter.dart';

import '../../nucleo/resultado.dart';
import '../../dominio/modelos/paciente.dart';
import '../servicos/erros_supabase.dart';

/// Acesso aos pacientes do psicólogo logado. O isolamento entre psicólogos
/// é garantido pelo banco (RLS); o `psicologo_id` é preenchido pelo próprio
/// banco com `auth.uid()` e nunca é enviado pelo app.
abstract class RepositorioPaciente {
  /// Pacientes em ordem alfabética, ativos e inativos.
  Future<Resultado<List<Paciente>>> listar();

  Future<Resultado<Paciente>> buscar(String id);

  Future<Resultado<Paciente>> criar(DadosPaciente dados);

  Future<Resultado<Paciente>> atualizar(String id, DadosPaciente dados);

  Future<Resultado<Paciente>> definirAtivo(String id, {required bool ativo});

  /// Exclusão definitiva. Falha com [TipoErro.emUso] se houver agendamentos
  /// (nesse caso o paciente deve ser desativado).
  Future<Resultado<void>> excluir(String id);
}

class RepositorioPacienteSupabase implements RepositorioPaciente {
  RepositorioPacienteSupabase(this._cliente);

  final SupabaseClient _cliente;

  SupabaseQueryBuilder get _tabela => _cliente.from('pacientes');

  static const _naoEncontrado = RegistroNaoEncontrado(
    ErroAplicativo(
      TipoErro.naoEncontrado,
      'Paciente não encontrado. Ele pode ter sido excluído.',
    ),
  );

  /// A FK de agendamentos impede excluir paciente com histórico.
  static ErroAplicativo? _traduzir(Object erro) =>
      erro is PostgrestException && erro.code == '23503'
      ? const ErroAplicativo(
          TipoErro.emUso,
          'Este paciente possui agendamentos e não pode ser excluído. '
          'Desative-o para ocultá-lo das listas.',
        )
      : null;

  /// Atualizações devolvem lista: vazia quando o registro não existe ou é de
  /// outro psicólogo (RLS), sem depender do erro 406 do `single()`.
  Future<Paciente> _unico(Future<List<Map<String, dynamic>>> consulta) async {
    final linhas = await consulta;
    if (linhas.isEmpty) throw _naoEncontrado;
    return Paciente.deMapa(linhas.single);
  }

  @override
  Future<Resultado<List<Paciente>>> listar() => executarComTratamento(() async {
    final linhas = await _tabela
        .select(Paciente.colunas)
        .order('nome', ascending: true);
    return linhas.map(Paciente.deMapa).toList();
  });

  @override
  Future<Resultado<Paciente>> buscar(String id) => executarComTratamento(
    () => _unico(_tabela.select(Paciente.colunas).eq('id', id)),
  );

  @override
  Future<Resultado<Paciente>> criar(DadosPaciente dados) =>
      executarComTratamento(
        () => _unico(_tabela.insert(dados.paraMapa()).select(Paciente.colunas)),
      );

  @override
  Future<Resultado<Paciente>> atualizar(String id, DadosPaciente dados) =>
      executarComTratamento(
        () => _unico(
          _tabela
              .update(dados.paraMapa())
              .eq('id', id)
              .select(Paciente.colunas),
        ),
      );

  @override
  Future<Resultado<Paciente>> definirAtivo(String id, {required bool ativo}) =>
      executarComTratamento(
        () => _unico(
          _tabela
              .update({'ativo': ativo})
              .eq('id', id)
              .select(Paciente.colunas),
        ),
      );

  @override
  Future<Resultado<void>> excluir(String id) => executarComTratamento(() async {
    final removidos = await _tabela.delete().eq('id', id).select('id');
    if (removidos.isEmpty) throw _naoEncontrado;
  }, traduzirEspecifico: _traduzir);
}
