import 'package:agenda_nexo/apresentacao/comum/notificacao_segura.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _Controlador extends ChangeNotifier with NotificacaoSegura {
  void avisar() => notificar();
}

void main() {
  test('notifica enquanto a tela está aberta', () {
    final c = _Controlador();
    var avisos = 0;
    c.addListener(() => avisos++);
    c.avisar();
    expect(avisos, 1);
    c.dispose();
  });

  test('resposta que chega depois de fechar a tela não lança erro', () {
    final c = _Controlador()..dispose();
    // Sem o mixin, notifyListeners após dispose lança FlutterError.
    expect(c.avisar, returnsNormally);
  });
}
