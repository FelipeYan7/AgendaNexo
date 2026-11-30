import 'package:agenda_nexo/configuracao/ambiente.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regras de segurança da configuração do app (valores fictícios).
void main() {
  void validar(String url, String chave) =>
      Ambiente.validarValores(url: url, chave: chave);

  const chavePublica = 'sb_publishable_exemploFicticio';

  test('aceita Supabase na nuvem com https e chave pública', () {
    expect(
      () => validar('https://exemplo.supabase.co', chavePublica),
      returnsNormally,
    );
  });

  test('aceita http apenas no Supabase local', () {
    for (final url in [
      'http://127.0.0.1:54321',
      'http://localhost:54321',
      'http://10.0.2.2:54321',
    ]) {
      expect(() => validar(url, chavePublica), returnsNormally, reason: url);
    }
    expect(
      () => validar('http://exemplo.supabase.co', chavePublica),
      throwsStateError,
    );
  });

  test('recusa configuração ausente', () {
    expect(() => validar('', chavePublica), throwsStateError);
    expect(() => validar('https://exemplo.supabase.co', ''), throwsStateError);
  });

  test('recusa chave secreta ou JWT de service_role', () {
    for (final chave in ['sb_secret_exemplo', 'eyJhbGciOiJIUzI1NiJ9.x.y']) {
      expect(
        () => validar('https://exemplo.supabase.co', chave),
        throwsStateError,
        reason: chave,
      );
    }
  });

  test('recusa URL inválida', () {
    expect(() => validar('nao-e-url', chavePublica), throwsStateError);
  });
}
