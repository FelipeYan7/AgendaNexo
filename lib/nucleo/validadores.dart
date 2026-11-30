import 'formatadores.dart';

/// Validadores de formulário. Espelham as regras do banco (o banco continua
/// sendo a autoridade; aqui o objetivo é dar retorno imediato ao usuário).
abstract final class Validadores {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _letra = RegExp(r'[A-Za-zÀ-ÿ]');
  static final _digito = RegExp(r'[0-9]');
  static final _codigo = RegExp(r'^[0-9]{6}$');

  /// Campo obrigatório. A [mensagem] é recebida pronta para evitar erros
  /// de concordância (ex.: "Informe a senha.").
  static String? obrigatorio(
    String? valor, {
    String mensagem = 'Campo obrigatório.',
  }) {
    if (valor == null || valor.trim().isEmpty) return mensagem;
    return null;
  }

  static String? nome(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Informe o nome.';
    if (texto.length < 2) return 'O nome deve ter ao menos 2 caracteres.';
    if (texto.length > 120) return 'O nome deve ter no máximo 120 caracteres.';
    return null;
  }

  static String? email(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Informe o e-mail.';
    if (!_email.hasMatch(texto)) return 'Informe um e-mail válido.';
    return null;
  }

  /// E-mail opcional (RN01): vazio é aceito; se preenchido, deve ser válido.
  static String? emailOpcional(String? valor) {
    if (valor == null || valor.trim().isEmpty) return null;
    return email(valor);
  }

  /// Mesma política configurada no Supabase Auth: mínimo de 8 caracteres,
  /// com letras e números.
  static String? senha(String? valor) {
    final texto = valor ?? '';
    if (texto.isEmpty) return 'Informe a senha.';
    if (texto.length < 8) return 'A senha deve ter ao menos 8 caracteres.';
    if (!_letra.hasMatch(texto) || !_digito.hasMatch(texto)) {
      return 'A senha deve conter letras e números.';
    }
    return null;
  }

  static String? Function(String?) confirmacaoSenha(String Function() senha) {
    return (valor) {
      if (valor == null || valor.isEmpty) return 'Confirme a senha.';
      if (valor != senha()) return 'As senhas não conferem.';
      return null;
    };
  }

  /// Telefone com DDD (aceita máscara): 10 dígitos para fixo ou 11 para
  /// celular. O banco guarda só dígitos e aplica a mesma regra.
  static String? telefone(String? valor) {
    final digitos = Formatadores.apenasDigitos(valor ?? '');
    if (digitos.isEmpty) return 'Informe o telefone.';
    if (digitos.length < 10 || digitos.length > 11) {
      return 'Informe o telefone com DDD (10 ou 11 dígitos).';
    }
    if (digitos.startsWith('0')) return 'DDD inválido.';
    if (digitos.length == 11 && digitos[2] != '9') {
      return 'Celular com 11 dígitos deve começar com 9 após o DDD.';
    }
    return null;
  }

  static String? codigoVerificacao(String? valor) {
    final texto = valor?.trim() ?? '';
    if (!_codigo.hasMatch(texto)) return 'Informe o código de 6 dígitos.';
    return null;
  }
}
