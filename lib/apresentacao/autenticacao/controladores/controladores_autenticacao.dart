import 'dart:async';

import '../../../nucleo/resultado.dart';
import '../../../dados/repositorios/repositorio_autenticacao.dart';
import '../../comum/controlador_acao.dart';

class ControladorLogin extends ControladorAcao {
  ControladorLogin(this._autenticacao);
  final RepositorioAutenticacao _autenticacao;

  Future<Resultado<void>?> entrar(String email, String senha) =>
      executar(() => _autenticacao.entrar(email: email, senha: senha));
}

class ControladorCadastro extends ControladorAcao {
  ControladorCadastro(this._autenticacao);
  final RepositorioAutenticacao _autenticacao;

  Future<Resultado<void>?> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) => executar(
    () => _autenticacao.cadastrar(nome: nome, email: email, senha: senha),
  );
}

/// Confirmação de e-mail por código, com espera entre reenvios.
class ControladorConfirmacaoEmail extends ControladorAcao {
  ControladorConfirmacaoEmail(this._autenticacao, {this.esperaReenvio = 60});

  final RepositorioAutenticacao _autenticacao;
  final int esperaReenvio;
  Timer? _temporizador;
  int _segundosParaReenvio = 0;

  int get segundosParaReenvio => _segundosParaReenvio;
  bool get podeReenviar => _segundosParaReenvio == 0 && !carregando;

  Future<Resultado<void>?> confirmar(String email, String codigo) => executar(
    () => _autenticacao.confirmarEmail(email: email, codigo: codigo),
  );

  Future<Resultado<void>?> reenviar(String email) async {
    if (!podeReenviar) return null;
    final resultado = await executar(
      () => _autenticacao.reenviarCodigoConfirmacao(email),
    );
    if (resultado is Sucesso) _iniciarEspera();
    return resultado;
  }

  void _iniciarEspera() {
    _segundosParaReenvio = esperaReenvio;
    _temporizador?.cancel();
    _temporizador = Timer.periodic(const Duration(seconds: 1), (temporizador) {
      _segundosParaReenvio--;
      if (_segundosParaReenvio <= 0) {
        _segundosParaReenvio = 0;
        temporizador.cancel();
      }
      notificar();
    });
    notificar();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}

enum EtapaRecuperacao { informarEmail, informarCodigo }

class ControladorRecuperacaoSenha extends ControladorAcao {
  ControladorRecuperacaoSenha(this._autenticacao);
  final RepositorioAutenticacao _autenticacao;

  EtapaRecuperacao _etapa = EtapaRecuperacao.informarEmail;
  EtapaRecuperacao get etapa => _etapa;

  Future<Resultado<void>?> solicitarCodigo(String email) async {
    final resultado = await executar(
      () => _autenticacao.solicitarRecuperacaoSenha(email),
    );
    if (resultado is Sucesso) {
      _etapa = EtapaRecuperacao.informarCodigo;
      notificar();
    }
    return resultado;
  }

  Future<Resultado<void>?> verificarCodigo(String email, String codigo) =>
      executar(
        () => _autenticacao.verificarCodigoRecuperacao(
          email: email,
          codigo: codigo,
        ),
      );

  void voltarParaEmail() {
    _etapa = EtapaRecuperacao.informarEmail;
    limparErro();
    notificar();
  }
}

class ControladorNovaSenha extends ControladorAcao {
  ControladorNovaSenha(this._autenticacao);
  final RepositorioAutenticacao _autenticacao;

  Future<Resultado<void>?> salvar(String senha) =>
      executar(() => _autenticacao.definirNovaSenha(senha));

  Future<void> cancelar() => _autenticacao.sair();
}
