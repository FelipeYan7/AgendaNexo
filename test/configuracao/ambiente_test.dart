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

  group('versão de teste (servidor na rede local)', () {
    test('converte o que o usuário digita na URL do Supabase local', () {
      expect(
        Ambiente.urlDoServidorLocal('192.168.0.15'),
        'http://192.168.0.15:54321',
      );
      expect(
        Ambiente.urlDoServidorLocal(' 192.168.0.15:6000 '),
        'http://192.168.0.15:6000',
      );
      expect(
        Ambiente.urlDoServidorLocal('http://10.0.0.7:54321/'),
        'http://10.0.0.7:54321',
      );
      expect(
        Ambiente.urlDoServidorLocal('172.20.1.2'),
        'http://172.20.1.2:54321',
      );
    });

    test('recusa endereços fora da rede local ou mal formados', () {
      for (final texto in [
        '',
        '8.8.8.8',
        '172.32.0.1',
        '192.168.0',
        '192.168.0.300',
        'https://192.168.0.15',
        'exemplo.com',
        '192.168.0.15/rest',
      ]) {
        expect(Ambiente.urlDoServidorLocal(texto), isNull, reason: texto);
      }
    });

    test('http em rede local só é aceito quando permitido', () {
      expect(
        () => Ambiente.validarValores(
          url: 'http://192.168.0.15:54321',
          chave: chavePublica,
        ),
        throwsStateError,
      );
      expect(
        () => Ambiente.validarValores(
          url: 'http://192.168.0.15:54321',
          chave: chavePublica,
          permitirRedeLocal: true,
        ),
        returnsNormally,
      );
      // Mesmo na versão de teste, endereço público exige https.
      expect(
        () => Ambiente.validarValores(
          url: 'http://8.8.8.8:54321',
          chave: chavePublica,
          permitirRedeLocal: true,
        ),
        throwsStateError,
      );
    });
  });
}
