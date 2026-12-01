import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../nucleo/resultado.dart';
import '../servicos/erros_supabase.dart';
import '../servicos/servico_autorizacao_google.dart';
import '../servicos/servico_calendario_google.dart';
import '../servicos/servico_fila_sincronizacao.dart';

enum SituacaoGoogle {
  /// Client ID não configurado neste build.
  indisponivel,
  desconectado,
  conectado,
}

/// Sincronização com o Google Calendar. O Supabase é a
/// fonte de verdade: cada alteração já está salva (com `versao` e
/// `sinc_status = pendente`) antes de ir ao Google.
abstract class RepositorioSincronizacao extends ChangeNotifier {
  SituacaoGoogle get situacao;
  bool get sincronizando;

  /// Conectado, mas sem autorização válida neste aparelho (ex.: página
  /// recarregada na web). Exige um toque em "Sincronizar".
  bool get precisaAutorizar;
  int get pendentes;
  int get comErro;
  ErroAplicativo? get ultimoErro;
  DateTime? get ultimaSincronizacao;

  /// Incrementa a cada rodada concluída (telas recarregam os status).
  int get rodadas;

  Future<void> carregarEstado();

  /// Ação do usuário: autoriza, cria o calendário "Atendimentos" e envia os
  /// próximos atendimentos.
  Future<Resultado<void>> conectar();

  Future<Resultado<void>> desconectar();

  /// Processa a fila de pendências. Sem [interativo], só usa autorização já
  /// existente e respeita a espera após falhas temporárias.
  Future<Resultado<void>> sincronizar({bool interativo = false});

  /// Logout: esquece a autorização Google e o estado do usuário anterior.
  Future<void> encerrarSessao();
}

class RepositorioSincronizacaoSupabase extends RepositorioSincronizacao {
  RepositorioSincronizacaoSupabase(
    this._fila,
    this._autorizacao, {
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  final ServicoFilaSincronizacao _fila;
  final AutorizacaoGoogle _autorizacao;
  final DateTime Function() _agora;

  /// Sem Client ID configurado a integração já começa indisponível (antes,
  /// uma tela aberta direto pelo endereço mostrava "Não conectado").
  late SituacaoGoogle _situacao = _autorizacao.disponivel
      ? SituacaoGoogle.desconectado
      : SituacaoGoogle.indisponivel;
  bool _sincronizando = false;
  bool _precisaAutorizar = false;
  int _pendentes = 0;
  int _comErro = 0;
  ErroAplicativo? _ultimoErro;
  DateTime? _ultimaSincronizacao;
  int _rodadas = 0;
  int _falhasSeguidas = 0;
  DateTime? _proximaTentativa;

  @override
  SituacaoGoogle get situacao => _situacao;
  @override
  bool get sincronizando => _sincronizando;
  @override
  bool get precisaAutorizar => _precisaAutorizar;
  @override
  int get pendentes => _pendentes;
  @override
  int get comErro => _comErro;
  @override
  ErroAplicativo? get ultimoErro => _ultimoErro;
  @override
  DateTime? get ultimaSincronizacao => _ultimaSincronizacao;
  @override
  int get rodadas => _rodadas;

  static const _erroAutorizacao = ErroAplicativo(
    TipoErro.semPermissao,
    'O Google não autorizou o acesso. Toque em "Sincronizar" para autorizar.',
  );

  static const _erroConexaoNaoConcluida = ErroAplicativo(
    TipoErro.semPermissao,
    'A conexão com o Google não foi concluída. Se a janela do Google '
    'não abriu, permita pop-ups para este site e tente de novo.',
  );

  @override
  Future<void> carregarEstado() async {
    if (!_autorizacao.disponivel) {
      _situacao = SituacaoGoogle.indisponivel;
      notifyListeners();
      return;
    }
    try {
      final integracao = await _fila.buscarIntegracao();
      _situacao = integracao?.ativo == true
          ? SituacaoGoogle.conectado
          : SituacaoGoogle.desconectado;
      await _atualizarContagem();
    } catch (e) {
      _ultimoErro = traduzirErro(e);
    }
    notifyListeners();
  }

  @override
  Future<Resultado<void>> conectar() async {
    if (_sincronizando || !_autorizacao.disponivel) {
      return const Resultado.ok(null);
    }
    // Marcado antes de qualquer espera: um segundo toque é ignorado.
    _sincronizando = true;
    // Na web, o popup só abre se a autorização for a PRIMEIRA chamada
    // assíncrona depois do toque.
    final calendario = await _autorizar(interativo: true);
    if (calendario == null) {
      _sincronizando = false;
      notifyListeners();
      return const Resultado.erro(_erroConexaoNaoConcluida);
    }
    _iniciarRodada();
    try {
      final integracao = await _fila.buscarIntegracao();
      final calendarioId = await _garantirCalendario(
        calendario,
        integracao?.calendarioId,
      );
      await _fila.salvarIntegracao(
        calendarioId: calendarioId,
        existe: integracao != null,
      );
      // Só os atendimentos que ainda não terminaram vão para o Google.
      await _fila.enfileirarProximos(_agora());
      _situacao = SituacaoGoogle.conectado;
      _precisaAutorizar = false;
      return await _processar(calendario, calendarioId);
    } on FalhaGoogle catch (f) {
      return _falhar(_erroDoGoogle(f));
    } catch (e) {
      return _falhar(traduzirErro(e));
    } finally {
      calendario.fechar();
      await _concluirRodada();
    }
  }

  @override
  Future<Resultado<void>> desconectar() async {
    if (_sincronizando) return const Resultado.ok(null);
    try {
      await _fila.desativarIntegracao();
      await _fila.encerrarFila();
      await _autorizacao.sair();
      _situacao = SituacaoGoogle.desconectado;
      _precisaAutorizar = false;
      _ultimoErro = null;
      await _atualizarContagem();
      notifyListeners();
      return const Resultado.ok(null);
    } catch (e) {
      return Resultado.erro(traduzirErro(e));
    }
  }

  @override
  Future<Resultado<void>> sincronizar({bool interativo = false}) async {
    if (_situacao != SituacaoGoogle.conectado || _sincronizando) {
      return const Resultado.ok(null);
    }
    final espera = _proximaTentativa;
    if (!interativo && espera != null && _agora().isBefore(espera)) {
      return const Resultado.ok(null);
    }
    // Marcado antes de qualquer espera: disparos simultâneos (abrir o app e
    // salvar um agendamento, por exemplo) não processam a fila duas vezes.
    _sincronizando = true;
    final calendario = await _autorizar(interativo: interativo);
    if (calendario == null) {
      _precisaAutorizar = true;
      // Atualiza a contagem para o aviso mostrar quantos aguardam envio.
      await _atualizarContagem();
      _sincronizando = false;
      notifyListeners();
      return interativo
          ? const Resultado.erro(_erroAutorizacao)
          : const Resultado.ok(null);
    }
    _precisaAutorizar = false;
    _iniciarRodada();
    try {
      final integracao = await _fila.buscarIntegracao();
      final calendarioId = await _garantirCalendario(
        calendario,
        integracao?.calendarioId,
        reenviarSeRecriado: true,
      );
      return await _processar(calendario, calendarioId);
    } on FalhaGoogle catch (f) {
      return _falhar(_erroDoGoogle(f));
    } catch (e) {
      return _falhar(traduzirErro(e));
    } finally {
      calendario.fechar();
      await _concluirRodada();
    }
  }

  @override
  Future<void> encerrarSessao() async {
    await _autorizacao.sair();
    _situacao = _autorizacao.disponivel
        ? SituacaoGoogle.desconectado
        : SituacaoGoogle.indisponivel;
    _precisaAutorizar = false;
    _pendentes = _comErro = _falhasSeguidas = 0;
    _ultimoErro = null;
    _ultimaSincronizacao = _proximaTentativa = null;
    notifyListeners();
  }

  /// Devolve `null` quando não há autorização (ou o usuário cancelou).
  Future<CalendarioGoogle?> _autorizar({required bool interativo}) async {
    try {
      return await _autorizacao.obterCalendario(interativo: interativo);
    } on GoogleSignInException {
      return null; // cancelado ou popup bloqueado
    }
  }

  Future<void> _atualizarContagem() async {
    try {
      final contagem = await _fila.contarFila();
      _pendentes = contagem.pendentes;
      _comErro = contagem.comErro;
    } catch (_) {
      // Sem conexão: mantém a contagem anterior; o erro principal, se houver,
      // já foi registrado pela operação que chamou.
    }
  }

  void _iniciarRodada() {
    _ultimoErro = null;
    notifyListeners();
  }

  Future<void> _concluirRodada() async {
    await _atualizarContagem();
    _sincronizando = false;
    _rodadas++;
    notifyListeners();
  }

  Resultado<void> _falhar(ErroAplicativo erro) {
    _ultimoErro = erro;
    return Resultado.erro(erro);
  }

  ErroAplicativo _erroDoGoogle(FalhaGoogle f) => switch (f.tipo) {
    TipoFalhaGoogle.semAutorizacao => _erroAutorizacao,
    TipoFalhaGoogle.limite ||
    TipoFalhaGoogle.temporaria => const ErroAplicativo(
      TipoErro.semConexao,
      'O Google Agenda está indisponível agora. Tentaremos de novo em breve.',
    ),
    _ => const ErroAplicativo(
      TipoErro.desconhecido,
      'Não foi possível sincronizar com o Google Agenda.',
    ),
  };

  /// Confere se o calendário salvo ainda existe (o usuário pode tê-lo
  /// apagado no Google); senão cria outro. Com [reenviarSeRecriado], salva o
  /// novo ID; se havia um calendário antes, os próximos atendimentos voltam
  /// para a fila para recriar os eventos.
  Future<String> _garantirCalendario(
    CalendarioGoogle calendario,
    String? salvo, {
    bool reenviarSeRecriado = false,
  }) async {
    if (salvo != null && await calendario.calendarioExiste(salvo)) return salvo;
    final novo = await calendario.criarCalendario();
    if (reenviarSeRecriado) await _fila.trocarCalendario(novo);
    if (salvo != null) await _fila.enfileirarProximos(_agora(), reenviar: true);
    return novo;
  }

  Future<Resultado<void>> _processar(
    CalendarioGoogle calendario,
    String calendarioId,
  ) async {
    for (final item in await _fila.buscarFila()) {
      try {
        await _enviar(calendario, calendarioId, item);
      } on FalhaGoogle catch (f) {
        await _fila.marcarErro(item.id, f.descricao);
        if (f.tipo == TipoFalhaGoogle.semAutorizacao) {
          await _autorizacao.descartarToken();
          _precisaAutorizar = true;
          return _falhar(_erroDoGoogle(f));
        }
        if (f.transitoria) {
          _agendarNovaTentativa();
          return _falhar(_erroDoGoogle(f));
        }
        // Recusa específica deste evento: segue com os demais.
        _ultimoErro = _erroDoGoogle(f);
      }
    }
    _falhasSeguidas = 0;
    _proximaTentativa = null;
    _ultimaSincronizacao = _agora();
    final erro = _ultimoErro;
    return erro == null ? const Resultado.ok(null) : Resultado.erro(erro);
  }

  /// Aplica um item da fila no Google e registra o resultado no Supabase.
  Future<void> _enviar(
    CalendarioGoogle calendario,
    String calendarioId,
    ItemFilaSincronizacao item,
  ) async {
    if (item.excluido) {
      await calendario.excluirEvento(calendarioId, item.eventoId);
      // Exclusão definitiva só depois de o Google confirmar.
      await _fila.excluirDefinitivamente(item.id);
      return;
    }
    if (item.cancelado) {
      await calendario.excluirEvento(calendarioId, item.eventoId);
    } else {
      await calendario.salvarEvento(
        calendarioId,
        EventoAtendimento(
          id: item.eventoId,
          inicio: item.inicio,
          fim: item.fim,
        ),
        novo: !item.jaEnviado,
      );
    }
    await _fila.marcarSincronizado(item.id, item.versao, _agora());
  }

  /// Espera exponencial: 5 s, 10 s, 20 s... até 10 min.
  void _agendarNovaTentativa() {
    _falhasSeguidas++;
    final segundos = min(600, 5 * pow(2, _falhasSeguidas - 1).toInt());
    _proximaTentativa = _agora().add(Duration(seconds: segundos));
  }
}
