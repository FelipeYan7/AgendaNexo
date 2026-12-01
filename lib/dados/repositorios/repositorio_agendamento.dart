import 'package:supabase_flutter/supabase_flutter.dart';

import '../../nucleo/resultado.dart';
import '../../dominio/modelos/agendamento.dart';
import '../servicos/erros_supabase.dart';

/// Agendamentos do psicólogo logado. As regras RN02 (sem horário passado)
/// e RN03 (sem sobreposição) são garantidas pelo banco; o app valida antes
/// só para dar retorno imediato.
abstract class RepositorioAgendamento {
  /// Agendamentos não excluídos que começam em [[de], [ate]), por horário.
  Future<Resultado<List<Agendamento>>> listarPeriodo(DateTime de, DateTime ate);

  Future<Resultado<Agendamento>> buscar(String id);

  Future<Resultado<Agendamento>> criar(DadosAgendamento dados);

  Future<Resultado<Agendamento>> atualizar(String id, DadosAgendamento dados);

  /// Exclui o agendamento. Se já houver evento no Google Calendar, marca
  /// como excluído (`excluido_em`): a sincronização remove o evento do Google
  /// e só então apaga o registro de vez.
  Future<Resultado<void>> excluir(Agendamento agendamento);
}

class RepositorioAgendamentoSupabase implements RepositorioAgendamento {
  RepositorioAgendamentoSupabase(this._cliente);

  final SupabaseClient _cliente;

  SupabaseQueryBuilder get _tabela => _cliente.from('agendamentos');

  static const _naoEncontrado = RegistroNaoEncontrado(
    ErroAplicativo(
      TipoErro.naoEncontrado,
      'Agendamento não encontrado. Ele pode ter sido excluído.',
    ),
  );

  /// Mensagens próprias para as regras de agendamento garantidas pelo banco.
  static ErroAplicativo? _traduzir(Object erro) {
    if (erro is! PostgrestException) return null;
    return switch (erro.code) {
      // RN02: trigger validar_agendamento_futuro.
      '23514' when erro.message.contains('passada') => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Não é possível agendar em data ou horário que já passou.',
      ),
      // Trigger validar_agendamento_fora_de_bloqueio.
      '23514' when erro.message.contains('bloqueado') => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Esse horário está bloqueado na agenda. Escolha outro horário.',
      ),
      // RN03: constraint de exclusão agendamentos_sem_sobreposicao.
      '23P01' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Já existe um atendimento nesse horário. Escolha outro horário.',
      ),
      // FK composta: paciente inexistente ou de outro psicólogo.
      '23503' => const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Paciente inválido. Escolha um paciente da sua lista.',
      ),
      _ => null,
    };
  }

  Future<Resultado<T>> _executar<T>(Future<T> Function() operacao) =>
      executarComTratamento(operacao, traduzirEspecifico: _traduzir);

  /// Lista em vez de `maybeSingle()`: num update sem linhas visíveis o SDK
  /// lança erro 406 em vez de devolver nulo.
  Future<Agendamento> _unico(
    Future<List<Map<String, dynamic>>> consulta,
  ) async {
    final linhas = await consulta;
    if (linhas.isEmpty) throw _naoEncontrado;
    return Agendamento.deMapa(linhas.single);
  }

  @override
  Future<Resultado<List<Agendamento>>> listarPeriodo(
    DateTime de,
    DateTime ate,
  ) => _executar(() async {
    final linhas = await _tabela
        .select(Agendamento.colunas)
        .isFilter('excluido_em', null)
        .gte('inicio', de.toUtc().toIso8601String())
        .lt('inicio', ate.toUtc().toIso8601String())
        // O padrão do SDK é decrescente; a agenda é em ordem de horário.
        .order('inicio', ascending: true);
    return linhas.map(Agendamento.deMapa).toList();
  });

  @override
  Future<Resultado<Agendamento>> buscar(String id) => _executar(
    () => _unico(
      _tabela
          .select(Agendamento.colunas)
          .eq('id', id)
          .isFilter('excluido_em', null),
    ),
  );

  @override
  Future<Resultado<Agendamento>> criar(DadosAgendamento dados) => _executar(
    () => _unico(_tabela.insert(dados.paraMapa()).select(Agendamento.colunas)),
  );

  @override
  Future<Resultado<Agendamento>> atualizar(String id, DadosAgendamento dados) =>
      _executar(
        () => _unico(
          _tabela
              .update(dados.paraMapa())
              .eq('id', id)
              .isFilter('excluido_em', null)
              .select(Agendamento.colunas),
        ),
      );

  @override
  Future<Resultado<void>> excluir(Agendamento agendamento) =>
      _executar(() async {
        final consulta = agendamento.possuiEventoGoogle
            ? _tabela.update({
                'excluido_em': DateTime.now().toUtc().toIso8601String(),
              })
            : _tabela.delete();
        final afetados = await consulta
            .eq('id', agendamento.id)
            .isFilter('excluido_em', null)
            .select('id');
        if (afetados.isEmpty) throw _naoEncontrado;
      });
}
