import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../nucleo/resultado.dart';

/// Registro inexistente ou fora do alcance do usuário (a RLS o esconde).
/// Lançada dentro de [executarComTratamento] quando uma operação não afeta
/// nenhuma linha; vira uma [Falha] com a mensagem [erro].
class RegistroNaoEncontrado implements Exception {
  const RegistroNaoEncontrado(this.erro);

  final ErroAplicativo erro;
}

/// Ponto único de tratamento de erros do acesso a dados: executa
/// [operacao] e converte qualquer exceção em [Falha], sem vazar detalhes
/// técnicos. [traduzirEspecifico] permite mensagens próprias de um
/// repositório (devolva `null` para usar a tradução padrão).
Future<Resultado<T>> executarComTratamento<T>(
  Future<T> Function() operacao, {
  ErroAplicativo? Function(Object erro)? traduzirEspecifico,
}) async {
  try {
    return Resultado.ok(await operacao());
  } on RegistroNaoEncontrado catch (e) {
    return Resultado.erro(e.erro);
  } catch (e) {
    return Resultado.erro(traduzirEspecifico?.call(e) ?? traduzirErro(e));
  }
}

/// Converte exceções do Supabase/rede em [ErroAplicativo] com mensagens em
/// português. Não repassa a mensagem original ao usuário (pode conter
/// detalhes técnicos) e não registra dados pessoais.
ErroAplicativo traduzirErro(Object erro) {
  // Falhas de socket chegam como http.ClientException (o pacote http as
  // embrulha), então não é preciso importar dart:io, ausente na web.
  if (erro is AuthRetryableFetchException ||
      erro is TimeoutException ||
      erro is http.ClientException) {
    return const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão com o servidor. Verifique sua internet e tente novamente.',
    );
  }

  if (erro is AuthWeakPasswordException) {
    return const ErroAplicativo(
      TipoErro.senhaFraca,
      'Senha fraca. Use ao menos 8 caracteres, com letras e números.',
    );
  }

  if (erro is AuthException) {
    return switch (erro.code) {
      'invalid_credentials' => const ErroAplicativo(
        TipoErro.credenciaisInvalidas,
        'E-mail ou senha incorretos.',
      ),
      'email_not_confirmed' => const ErroAplicativo(
        TipoErro.emailNaoConfirmado,
        'Confirme seu e-mail antes de entrar.',
      ),
      'weak_password' => const ErroAplicativo(
        TipoErro.senhaFraca,
        'Senha fraca. Use ao menos 8 caracteres, com letras e números.',
      ),
      'same_password' => const ErroAplicativo(
        TipoErro.senhaFraca,
        'A nova senha deve ser diferente da atual.',
      ),
      'otp_expired' => const ErroAplicativo(
        TipoErro.codigoInvalido,
        'Código inválido ou expirado. Solicite um novo código.',
      ),
      'over_email_send_rate_limit' ||
      'over_request_rate_limit' => const ErroAplicativo(
        TipoErro.limiteExcedido,
        'Muitas tentativas em pouco tempo. Aguarde alguns minutos.',
      ),
      _ => const ErroAplicativo(
        TipoErro.desconhecido,
        'Não foi possível concluir a operação. Tente novamente.',
      ),
    };
  }

  if (erro is PostgrestException) return _traduzirPostgrest(erro);

  return const ErroAplicativo(
    TipoErro.desconhecido,
    'Ocorreu um erro inesperado. Tente novamente.',
  );
}

/// Erros da Data API (PostgREST). Os códigos são os do PostgreSQL
/// (SQLSTATE) ou os próprios do PostgREST (prefixo PGRST).
ErroAplicativo _traduzirPostgrest(PostgrestException erro) {
  return switch (erro.code) {
    // check_violation / not_null_violation: regras do banco (RN01, RN02).
    '23514' || '23502' || '22P02' => const ErroAplicativo(
      TipoErro.dadosInvalidos,
      'Dados inválidos. Revise os campos e tente novamente.',
    ),
    // foreign_key_violation: registro ainda referenciado por outro.
    '23503' => const ErroAplicativo(
      TipoErro.emUso,
      'Este registro está vinculado a outros dados e não pode ser excluído.',
    ),
    // exclusion_violation: horário sobreposto (RN03).
    '23P01' => const ErroAplicativo(
      TipoErro.dadosInvalidos,
      'Já existe um agendamento nesse horário.',
    ),
    '42501' => const ErroAplicativo(
      TipoErro.semPermissao,
      'Você não tem permissão para esta operação.',
    ),
    // .single() sem linhas: não existe ou pertence a outro psicólogo.
    'PGRST116' => const ErroAplicativo(
      TipoErro.naoEncontrado,
      'Registro não encontrado. Ele pode ter sido excluído.',
    ),
    'PGRST301' || 'PGRST303' => const ErroAplicativo(
      TipoErro.sessaoExpirada,
      'Sua sessão expirou. Entre novamente.',
    ),
    _ => const ErroAplicativo(
      TipoErro.desconhecido,
      'Não foi possível concluir a operação. Tente novamente.',
    ),
  };
}
