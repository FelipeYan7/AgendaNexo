import 'package:flutter/foundation.dart';

import '../../nucleo/resultado.dart';
import 'notificacao_segura.dart';

/// Base dos controladores de telas com ações assíncronas: controla o estado de
/// carregamento e a mensagem de erro exibida.
abstract class ControladorAcao extends ChangeNotifier with NotificacaoSegura {
  bool _carregando = false;
  ErroAplicativo? _erro;

  bool get carregando => _carregando;
  ErroAplicativo? get erro => _erro;

  /// Executa [acao] ignorando chamadas repetidas enquanto outra está em
  /// andamento (evita duplo toque em "Salvar").
  @protected
  Future<Resultado<T>?> executar<T>(
    Future<Resultado<T>> Function() acao,
  ) async {
    if (_carregando) return null;
    _carregando = true;
    _erro = null;
    notificar();

    final resultado = await acao();

    _carregando = false;
    if (resultado is Falha<T>) _erro = resultado.erro;
    notificar();
    return resultado;
  }

  /// Aplica uma alteração feita pelo usuário num campo: o erro exibido se
  /// refere aos dados anteriores, então deixa de valer.
  @protected
  void alterarCampo(void Function() alteracao) {
    alteracao();
    _erro = null;
    notificar();
  }

  void limparErro() {
    if (_erro == null) return;
    _erro = null;
    notificar();
  }
}
