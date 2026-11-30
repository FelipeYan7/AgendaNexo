import 'dart:async';

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_autenticacao.dart';

/// Implementação em memória de [RepositorioAutenticacao], usada SOMENTE em testes.
/// Permite programar o resultado de cada operação e registrar as chamadas.
class RepositorioAutenticacaoFalso extends RepositorioAutenticacao {
  RepositorioAutenticacaoFalso({bool autenticado = false})
    : _autenticado = autenticado; // ignore: prefer_initializing_formals

  bool _autenticado;
  bool _aguardandoNovaSenha = false;

  final chamadas = <String>[];

  Resultado<void> resultadoEntrar = const Resultado.ok(null);
  Resultado<void> resultadoCadastrar = const Resultado.ok(null);
  Resultado<void> resultadoConfirmar = const Resultado.ok(null);
  Resultado<void> resultadoReenviar = const Resultado.ok(null);
  Resultado<void> resultadoSolicitarRecuperacao = const Resultado.ok(null);
  Resultado<void> resultadoVerificarRecuperacao = const Resultado.ok(null);
  Resultado<void> resultadoNovaSenha = const Resultado.ok(null);

  /// Quando definido, [entrar] aguarda este completer (para testar o estado
  /// de carregamento).
  Completer<void>? travaEntrar;

  @override
  bool get autenticado => _autenticado;

  @override
  bool get aguardandoNovaSenha => _aguardandoNovaSenha;

  @override
  String? get nomeUsuario => _autenticado ? 'Maria Fictícia' : null;

  @override
  String? get emailUsuario => _autenticado ? 'maria@exemplo.test' : null;

  void _logar() {
    _autenticado = true;
    notifyListeners();
  }

  @override
  Future<Resultado<void>> entrar({
    required String email,
    required String senha,
  }) async {
    chamadas.add('entrar:$email');
    await travaEntrar?.future;
    if (resultadoEntrar is Sucesso) _logar();
    return resultadoEntrar;
  }

  @override
  Future<Resultado<void>> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    chamadas.add('cadastrar:$nome:$email');
    return resultadoCadastrar;
  }

  @override
  Future<Resultado<void>> confirmarEmail({
    required String email,
    required String codigo,
  }) async {
    chamadas.add('confirmar:$email:$codigo');
    if (resultadoConfirmar is Sucesso) _logar();
    return resultadoConfirmar;
  }

  @override
  Future<Resultado<void>> reenviarCodigoConfirmacao(String email) async {
    chamadas.add('reenviar:$email');
    return resultadoReenviar;
  }

  @override
  Future<Resultado<void>> solicitarRecuperacaoSenha(String email) async {
    chamadas.add('solicitarRecuperacao:$email');
    return resultadoSolicitarRecuperacao;
  }

  @override
  Future<Resultado<void>> verificarCodigoRecuperacao({
    required String email,
    required String codigo,
  }) async {
    chamadas.add('verificarRecuperacao:$email:$codigo');
    if (resultadoVerificarRecuperacao is Sucesso) {
      _aguardandoNovaSenha = true;
      _logar();
    }
    return resultadoVerificarRecuperacao;
  }

  @override
  Future<Resultado<void>> definirNovaSenha(String senha) async {
    chamadas.add('novaSenha');
    if (resultadoNovaSenha is Sucesso) {
      _aguardandoNovaSenha = false;
      notifyListeners();
    }
    return resultadoNovaSenha;
  }

  @override
  Future<void> sair() async {
    chamadas.add('sair');
    _autenticado = false;
    _aguardandoNovaSenha = false;
    notifyListeners();
  }
}
