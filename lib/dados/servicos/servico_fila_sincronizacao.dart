import 'package:supabase_flutter/supabase_flutter.dart';

/// Item da fila de sincronização: agendamento a enviar, atualizar ou
/// remover do Google Calendar.
class ItemFilaSincronizacao {
  const ItemFilaSincronizacao({
    required this.id,
    required this.eventoId,
    required this.inicio,
    required this.fim,
    required this.cancelado,
    required this.excluido,
    required this.versao,
    required this.jaEnviado,
  });

  factory ItemFilaSincronizacao.deMapa(Map<String, dynamic> mapa) =>
      ItemFilaSincronizacao(
        id: mapa['id'] as String,
        eventoId: mapa['google_event_id'] as String,
        inicio: DateTime.parse(mapa['inicio'] as String),
        fim: DateTime.parse(mapa['fim'] as String),
        cancelado: mapa['status'] == 'cancelado',
        excluido: mapa['excluido_em'] != null,
        versao: mapa['versao'] as int,
        jaEnviado: (mapa['sinc_versao'] as int) > 0,
      );

  final String id;

  /// ID do evento no Google (UUID sem hífens, gerado pelo banco).
  final String eventoId;
  final DateTime inicio;
  final DateTime fim;
  final bool cancelado;

  /// Excluído no app (`excluido_em`), aguardando a remoção no Google.
  final bool excluido;

  /// Versão atual do agendamento; só ela é marcada como sincronizada.
  final int versao;
  final bool jaEnviado;
}

/// Acesso cru ao Supabase para a sincronização: tabela
/// `integracoes_google` e colunas `sinc_*` de `agendamentos`. As regras
/// (quando enviar, como reagir a falhas) ficam no repositório.
///
/// Toda alteração tem filtro explícito: a Data API recusa UPDATE/DELETE sem
/// WHERE, e a RLS restringe as linhas ao psicólogo logado.
class ServicoFilaSincronizacao {
  ServicoFilaSincronizacao(this._cliente);

  final SupabaseClient _cliente;

  static const _filtroFila =
      'sinc_status.in.(pendente,erro),excluido_em.not.is.null';

  SupabaseQueryBuilder get _integracoes => _cliente.from('integracoes_google');
  SupabaseQueryBuilder get _agendamentos => _cliente.from('agendamentos');

  /// Configuração do usuário (`null` se nunca conectou).
  Future<({bool ativo, String? calendarioId})?> buscarIntegracao() async {
    final linha = await _integracoes
        .select('ativo, calendario_id')
        .maybeSingle();
    if (linha == null) return null;
    return (
      ativo: linha['ativo'] as bool,
      calendarioId: linha['calendario_id'] as String?,
    );
  }

  Future<void> salvarIntegracao({
    required String calendarioId,
    required bool existe,
  }) async {
    final dados = {'calendario_id': calendarioId, 'ativo': true};
    if (existe) {
      await _integracoes.update(dados).not('psicologo_id', 'is', null);
    } else {
      await _integracoes.insert(dados);
    }
  }

  Future<void> trocarCalendario(String calendarioId) => _integracoes
      .update({'calendario_id': calendarioId})
      .not('psicologo_id', 'is', null);

  Future<void> desativarIntegracao() =>
      _integracoes.update({'ativo': false}).not('psicologo_id', 'is', null);

  Future<({int pendentes, int comErro})> contarFila() async {
    final linhas = await _agendamentos.select('sinc_status').or(_filtroFila);
    final comErro = linhas.where((l) => l['sinc_status'] == 'erro').length;
    return (pendentes: linhas.length - comErro, comErro: comErro);
  }

  /// Itens a processar, dos mais antigos aos mais recentes.
  Future<List<ItemFilaSincronizacao>> buscarFila({int limite = 200}) async {
    final linhas = await _agendamentos
        .select(
          'id, google_event_id, inicio, fim, status, versao, sinc_versao, '
          'excluido_em',
        )
        .or(_filtroFila)
        .order('atualizado_em', ascending: true)
        .limit(limite);
    return linhas.map(ItemFilaSincronizacao.deMapa).toList();
  }

  /// Põe na fila os atendimentos que ainda não terminaram ([agora] em
  /// diante). Com [reenviar], inclui os já sincronizados e zera
  /// `sinc_versao` para recriar os eventos (calendário apagado no Google).
  Future<void> enfileirarProximos(DateTime agora, {bool reenviar = false}) {
    final consulta = _agendamentos.update({
      'sinc_status': 'pendente',
      if (reenviar) 'sinc_versao': 0,
    });
    final filtrada = reenviar
        ? consulta.not('sinc_status', 'is', null)
        : consulta.eq('sinc_status', 'desativada');
    return filtrada
        .isFilter('excluido_em', null)
        .gte('fim', agora.toUtc().toIso8601String());
  }

  /// Marca como sincronizada só a [versao] enviada: se o agendamento mudou
  /// durante o envio, nada é atualizado e ele continua pendente.
  Future<void> marcarSincronizado(String id, int versao, DateTime agora) =>
      _agendamentos
          .update({
            'sinc_status': 'sincronizado',
            'sinc_versao': versao,
            'sinc_erro': null,
            'sinc_em': agora.toUtc().toIso8601String(),
          })
          .eq('id', id)
          .eq('versao', versao);

  /// [descricao] é técnica e curta (ex.: "HTTP 429"), sem dados pessoais.
  Future<void> marcarErro(String id, String descricao) => _agendamentos
      .update({'sinc_status': 'erro', 'sinc_erro': descricao})
      .eq('id', id);

  /// Exclusão definitiva, depois de o Google confirmar a remoção.
  Future<void> excluirDefinitivamente(String id) =>
      _agendamentos.delete().eq('id', id).not('excluido_em', 'is', null);

  /// Ao desconectar: pendências deixam de valer e os excluídos que
  /// aguardavam o Google são apagados de vez.
  Future<void> encerrarFila() async {
    await _agendamentos
        .update({'sinc_status': 'desativada', 'sinc_erro': null})
        .inFilter('sinc_status', ['pendente', 'erro'])
        .isFilter('excluido_em', null);
    await _agendamentos.delete().not('excluido_em', 'is', null);
  }
}
