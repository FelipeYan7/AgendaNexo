import 'package:agenda_nexo/nucleo/validadores.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validadores.email', () {
    test('aceita e-mail válido', () {
      expect(Validadores.email('ana@exemplo.test'), isNull);
      expect(Validadores.email('  ana@exemplo.test  '), isNull);
    });

    test('rejeita vazio e formatos inválidos', () {
      expect(Validadores.email(''), isNotNull);
      expect(Validadores.email(null), isNotNull);
      expect(Validadores.email('ana'), isNotNull);
      expect(Validadores.email('ana@exemplo'), isNotNull);
      expect(Validadores.email('ana @exemplo.test'), isNotNull);
    });
  });

  group('Validadores.emailOpcional (RN01)', () {
    test('vazio é aceito', () => expect(Validadores.emailOpcional(''), isNull));
    test('preenchido precisa ser válido', () {
      expect(Validadores.emailOpcional('invalido'), isNotNull);
      expect(Validadores.emailOpcional('ok@exemplo.test'), isNull);
    });
  });

  group('Validadores.senha (mesma política do Supabase Auth)', () {
    test('exige 8 caracteres, letras e números', () {
      expect(Validadores.senha('abc123'), contains('8 caracteres'));
      expect(Validadores.senha('abcdefgh'), contains('letras e números'));
      expect(Validadores.senha('12345678'), contains('letras e números'));
      expect(Validadores.senha('senha123'), isNull);
    });
  });

  group('Validadores.nome', () {
    test('limites de 2 a 120 caracteres', () {
      expect(Validadores.nome(' A '), isNotNull);
      expect(Validadores.nome('Ana'), isNull);
      expect(Validadores.nome('a' * 121), isNotNull);
    });
  });

  test('confirmacaoSenha compara com a senha atual', () {
    var senha = 'senha123';
    final validar = Validadores.confirmacaoSenha(() => senha);
    expect(validar('senha123'), isNull);
    expect(validar('outra123'), 'As senhas não conferem.');
    senha = 'outra123';
    expect(validar('outra123'), isNull);
  });

  test('codigoVerificacao exige exatamente 6 dígitos', () {
    expect(Validadores.codigoVerificacao('123456'), isNull);
    expect(Validadores.codigoVerificacao('12345'), isNotNull);
    expect(Validadores.codigoVerificacao('12345a'), isNotNull);
  });
}
