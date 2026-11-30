import 'package:flutter/foundation.dart';

/// Evita notificar uma tela que já foi fechada. Operações assíncronas (rede,
/// temporizadores) podem terminar depois do `dispose`, e `notifyListeners`
/// num [ChangeNotifier] descartado lança erro.
///
/// Todo controlador de tela deve usar [notificar] em vez de
/// `notifyListeners`.
mixin NotificacaoSegura on ChangeNotifier {
  bool _descartado = false;

  @protected
  void notificar() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
