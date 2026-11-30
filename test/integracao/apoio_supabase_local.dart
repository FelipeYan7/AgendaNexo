import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Apoio aos testes de integração REAL contra o Supabase LOCAL (Docker).
/// Só roda com as variáveis abaixo; nunca aponte para produção, pois os
/// testes criam usuários fictícios:
///   SUPABASE_TESTE_URL=http://127.0.0.1:54321
///   SUPABASE_TESTE_KEY=(publishable key de `npx supabase status`)
///   MAILPIT_TESTE_URL=http://127.0.0.1:54324
class SupabaseLocal {
  SupabaseLocal._(this.url, this.chave, this.mailpit);

  final String url;
  final String chave;
  final String mailpit;

  /// `null` quando o ambiente não está configurado (testes são pulados).
  static final SupabaseLocal? config = () {
    final variaveis = Platform.environment;
    final url = variaveis['SUPABASE_TESTE_URL'];
    final chave = variaveis['SUPABASE_TESTE_KEY'];
    final mailpit = variaveis['MAILPIT_TESTE_URL'];
    if (url == null || chave == null || mailpit == null) return null;
    return SupabaseLocal._(url, chave, mailpit);
  }();

  SupabaseClient novoCliente() => SupabaseClient(
    url,
    chave,
    authOptions: AuthClientOptions(pkceAsyncStorage: ArmazenamentoMemoria()),
  );

  /// Busca o código de 6 dígitos do e-mail mais recente com [assunto].
  Future<String> lerCodigo(String email, String assunto) async {
    for (var tentativa = 0; tentativa < 20; tentativa++) {
      final busca = await http.get(
        Uri.parse(
          '$mailpit/api/v1/search',
        ).replace(queryParameters: {'query': 'to:"$email" subject:"$assunto"'}),
      );
      final mensagens = (jsonDecode(busca.body)['messages'] as List);
      if (mensagens.isNotEmpty) {
        final id = mensagens.first['ID'];
        final mensagem = await http.get(
          Uri.parse('$mailpit/api/v1/message/$id'),
        );
        final texto = jsonDecode(mensagem.body)['HTML'] as String;
        return RegExp(r'\b(\d{6})\b').firstMatch(texto)!.group(1)!;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    fail('E-mail "$assunto" não chegou ao Mailpit.');
  }

  /// Cria um usuário fictício, confirma o e-mail pelo código e devolve um
  /// cliente autenticado como ele.
  Future<SupabaseClient> usuarioConfirmado(String prefixo) async {
    final email =
        '$prefixo.${DateTime.now().microsecondsSinceEpoch}@exemplo.test';
    final cliente = novoCliente();
    await cliente.auth.signUp(
      email: email,
      password: 'senhaTeste1',
      data: {'nome': 'Usuário Fictício'},
    );
    final codigo = await lerCodigo(email, 'confirmação');
    await cliente.auth.verifyOTP(
      email: email,
      token: codigo,
      type: OtpType.signup,
    );
    return cliente;
  }
}

class ArmazenamentoMemoria extends GotrueAsyncStorage {
  final _dados = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => _dados[key];
  @override
  Future<void> setItem({required String key, required String value}) async =>
      _dados[key] = value;
  @override
  Future<void> removeItem({required String key}) async => _dados.remove(key);
}
