import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../nucleo/resultado.dart';
import '../servicos/erros_supabase.dart';

/// Contrato de autenticação usado pela interface. A implementação real é
/// [RepositorioAutenticacaoSupabase]; os testes usam uma implementação falsa.
///
/// É um [ChangeNotifier] para que o roteador reaja a login/logout.
abstract class RepositorioAutenticacao extends ChangeNotifier {
  bool get autenticado;

  /// Verdadeiro entre a validação do código de recuperação e a definição
  /// da nova senha. Força o usuário a concluir a troca de senha.
  bool get aguardandoNovaSenha;

  String? get nomeUsuario;
  String? get emailUsuario;

  Future<Resultado<void>> entrar({
    required String email,
    required String senha,
  });

  Future<Resultado<void>> cadastrar({
    required String nome,
    required String email,
    required String senha,
  });

  Future<Resultado<void>> confirmarEmail({
    required String email,
    required String codigo,
  });

  Future<Resultado<void>> reenviarCodigoConfirmacao(String email);

  Future<Resultado<void>> solicitarRecuperacaoSenha(String email);

  Future<Resultado<void>> verificarCodigoRecuperacao({
    required String email,
    required String codigo,
  });

  Future<Resultado<void>> definirNovaSenha(String senha);

  Future<void> sair();
}

class RepositorioAutenticacaoSupabase extends RepositorioAutenticacao {
  RepositorioAutenticacaoSupabase(this._autenticacao) {
    _inscricao = _autenticacao.onAuthStateChange.listen(
      (_) => notifyListeners(),
      // Erros de renovação de sessão são tratados nas próprias chamadas.
      onError: (Object _) {},
    );
  }

  final GoTrueClient _autenticacao;
  late final StreamSubscription<AuthState> _inscricao;
  bool _aguardandoNovaSenha = false;

  @override
  bool get autenticado => _autenticacao.currentSession != null;

  @override
  bool get aguardandoNovaSenha => _aguardandoNovaSenha && autenticado;

  @override
  String? get nomeUsuario =>
      _autenticacao.currentUser?.userMetadata?['nome'] as String?;

  @override
  String? get emailUsuario => _autenticacao.currentUser?.email;

  /// As respostas do SDK não interessam à interface: só sucesso ou falha.
  Future<Resultado<void>> _executar(Future<Object?> Function() acao) =>
      executarComTratamento<void>(() async {
        await acao();
      });

  String _normalizar(String email) => email.trim().toLowerCase();

  @override
  Future<Resultado<void>> entrar({
    required String email,
    required String senha,
  }) => _executar(
    () => _autenticacao.signInWithPassword(
      email: _normalizar(email),
      password: senha,
    ),
  );

  @override
  Future<Resultado<void>> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) {
    // Com confirmação de e-mail ativa, o Supabase não informa se o e-mail já
    // existe (evita enumeração de contas): o fluxo segue para o código.
    return _executar(
      () => _autenticacao.signUp(
        email: _normalizar(email),
        password: senha,
        data: {'nome': nome.trim()},
      ),
    );
  }

  @override
  Future<Resultado<void>> confirmarEmail({
    required String email,
    required String codigo,
  }) => _executar(
    () => _autenticacao.verifyOTP(
      email: _normalizar(email),
      token: codigo.trim(),
      type: OtpType.signup,
    ),
  );

  @override
  Future<Resultado<void>> reenviarCodigoConfirmacao(String email) => _executar(
    () => _autenticacao.resend(email: _normalizar(email), type: OtpType.signup),
  );

  @override
  Future<Resultado<void>> solicitarRecuperacaoSenha(String email) =>
      _executar(() => _autenticacao.resetPasswordForEmail(_normalizar(email)));

  @override
  Future<Resultado<void>> verificarCodigoRecuperacao({
    required String email,
    required String codigo,
  }) async {
    // Marcado antes da chamada: o evento de login chega durante o verifyOTP
    // e o roteador precisa saber que deve ir para a tela de nova senha.
    _aguardandoNovaSenha = true;
    final resultado = await _executar(
      () => _autenticacao.verifyOTP(
        email: _normalizar(email),
        token: codigo.trim(),
        type: OtpType.recovery,
      ),
    );
    if (resultado is Falha) _aguardandoNovaSenha = false;
    notifyListeners();
    return resultado;
  }

  @override
  Future<Resultado<void>> definirNovaSenha(String senha) async {
    final resultado = await _executar(
      () => _autenticacao.updateUser(UserAttributes(password: senha)),
    );
    if (resultado is Sucesso) {
      _aguardandoNovaSenha = false;
      notifyListeners();
    }
    return resultado;
  }

  @override
  Future<void> sair() async {
    _aguardandoNovaSenha = false;
    try {
      await _autenticacao.signOut();
    } catch (_) {
      // Mesmo sem rede, a sessão local é removida pelo SDK.
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _inscricao.cancel();
    super.dispose();
  }
}
