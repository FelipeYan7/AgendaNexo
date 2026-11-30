import 'package:agenda_nexo/aplicativo/roteador.dart';
import 'package:agenda_nexo/aplicativo/rotas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? ir(String destino, {bool logado = false, bool novaSenha = false}) =>
      redirecionar(
        autenticado: logado,
        aguardandoNovaSenha: novaSenha,
        destino: destino,
      );

  group('sem login', () {
    test('rotas protegidas levam ao login', () {
      expect(ir(Rotas.inicio), Rotas.entrar);
      expect(ir(Rotas.novaSenha), Rotas.entrar);
    });

    test('rotas públicas são permitidas', () {
      for (final rota in Rotas.publicas) {
        expect(ir(rota), isNull, reason: rota);
      }
    });
  });

  group('com login', () {
    test('rotas públicas levam ao início', () {
      expect(ir(Rotas.entrar, logado: true), Rotas.inicio);
      expect(ir(Rotas.cadastro, logado: true), Rotas.inicio);
    });

    test(
      'início é permitido',
      () => expect(ir(Rotas.inicio, logado: true), isNull),
    );

    test('nova senha sem recuperação em andamento volta ao início', () {
      expect(ir(Rotas.novaSenha, logado: true), Rotas.inicio);
    });
  });

  test('recuperação em andamento obriga a definir a nova senha', () {
    expect(ir(Rotas.inicio, logado: true, novaSenha: true), Rotas.novaSenha);
    expect(ir(Rotas.entrar, logado: true, novaSenha: true), Rotas.novaSenha);
    expect(ir(Rotas.novaSenha, logado: true, novaSenha: true), isNull);
  });
}
