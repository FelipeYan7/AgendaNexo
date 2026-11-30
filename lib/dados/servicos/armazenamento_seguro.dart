import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persiste a sessão do Supabase no armazenamento seguro do sistema, em vez
/// do SharedPreferences padrão (texto puro).
///
/// Limite conhecido: no Android a chave fica no Keystore (hardware), mas na
/// web o flutter_secure_storage cifra com WebCrypto e guarda a chave no
/// próprio navegador (localStorage). Isso protege contra leitura casual, não
/// contra um script malicioso na mesma origem (XSS). Na web, a defesa real é
/// não ter XSS: Flutter não interpreta HTML e o app não usa `HtmlElementView`.
class ArmazenamentoSessaoSeguro extends LocalStorage {
  const ArmazenamentoSessaoSeguro({
    this.armazenamento = const FlutterSecureStorage(),
    this.chave = 'agendanexo.sessao',
  });

  final FlutterSecureStorage armazenamento;
  final String chave;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => armazenamento.containsKey(key: chave);

  @override
  Future<String?> accessToken() => armazenamento.read(key: chave);

  @override
  Future<void> persistSession(String persistSessionString) =>
      armazenamento.write(key: chave, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => armazenamento.delete(key: chave);
}

/// Guarda o *code verifier* do fluxo PKCE no armazenamento seguro.
class ArmazenamentoPkceSeguro extends GotrueAsyncStorage {
  const ArmazenamentoPkceSeguro({
    this.armazenamento = const FlutterSecureStorage(),
    this.prefixo = 'agendanexo.pkce.',
  });

  final FlutterSecureStorage armazenamento;
  final String prefixo;

  @override
  Future<String?> getItem({required String key}) =>
      armazenamento.read(key: '$prefixo$key');

  @override
  Future<void> setItem({required String key, required String value}) =>
      armazenamento.write(key: '$prefixo$key', value: value);

  @override
  Future<void> removeItem({required String key}) =>
      armazenamento.delete(key: '$prefixo$key');
}
