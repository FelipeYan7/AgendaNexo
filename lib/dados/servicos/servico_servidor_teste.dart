import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Endereço do Supabase local usado pela versão de TESTE do app (APK para
/// celular físico, com `SERVIDOR_CONFIGURAVEL=true`). Fica guardado no
/// aparelho; nas demais versões o endereço vem do build.
class ServicoServidorTeste {
  ServicoServidorTeste({
    this._armazenamento = const FlutterSecureStorage(),
    http.Client? cliente,
  }) : _cliente = cliente ?? http.Client();

  final FlutterSecureStorage _armazenamento;
  final http.Client _cliente;

  static const _chave = 'agendanexo.servidor_teste';

  Future<String?> ler() => _armazenamento.read(key: _chave);

  Future<void> salvar(String url) =>
      _armazenamento.write(key: _chave, value: url);

  Future<void> esquecer() => _armazenamento.delete(key: _chave);

  /// Verifica se há um Supabase respondendo em [url] (rota de saúde do
  /// Auth). Falso se não houver resposta em [limite].
  Future<bool> responde(
    String url,
    String chavePublica, {
    Duration limite = const Duration(seconds: 6),
  }) async {
    try {
      final resposta = await _cliente
          .get(
            Uri.parse('$url/auth/v1/health'),
            headers: {'apikey': chavePublica},
          )
          .timeout(limite);
      return resposta.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

/// Servidor de teste em uso, exposto às telas para mostrar o endereço e
/// permitir trocá-lo (só existe na versão de teste).
class ServidorTesteAtivo {
  const ServidorTesteAtivo({required this.endereco, required this.trocar});

  /// URL do Supabase local em uso (ex.: http://192.168.0.15:54321).
  final String endereco;

  /// Esquece o endereço salvo e volta à tela de configuração.
  final Future<void> Function() trocar;
}
