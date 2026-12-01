/// Configuração do ambiente, injetada em tempo de compilação com
/// `--dart-define-from-file=env/<ambiente>.json` (veja `env/exemplo.json`).
///
/// Somente valores públicos ficam aqui: a URL do Supabase, a *publishable key*
/// (protegida pela RLS) e o Client ID OAuth do Google. Chaves secretas
/// (secret/service_role) NUNCA devem ser colocadas no app: tudo o que vai
/// no app pode ser extraído do APK ou do JavaScript da versão web.
abstract final class Ambiente {
  // Os nomes entre aspas são o contrato com os arquivos env/*.json.
  static const urlSupabase = String.fromEnvironment('SUPABASE_URL');
  static const chavePublicaSupabase = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const idClienteWebGoogle = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Versão de TESTE (APK para celular físico): o endereço do Supabase local
  /// é informado no próprio app, na primeira abertura, em vez de ir no
  /// build. Desligado em qualquer outra compilação.
  static const servidorConfiguravel = bool.fromEnvironment(
    'SERVIDOR_CONFIGURAVEL',
  );

  /// Porta padrão da API do Supabase local.
  static const portaPadraoLocal = 54321;

  /// Lança [StateError] se a configuração estiver ausente ou insegura.
  /// [url] substitui a do build (servidor de teste informado no app).
  static void validar({String? url}) => validarValores(
    url: url ?? urlSupabase,
    chave: chavePublicaSupabase,
    permitirRedeLocal: servidorConfiguravel,
  );

  /// Converte o que o usuário digitou ("192.168.0.15", "192.168.0.15:54321"
  /// ou "http://192.168.0.15:54321") na URL do Supabase local. `null` se o
  /// texto não for um endereço de rede local válido.
  static String? urlDoServidorLocal(String digitado) {
    var texto = digitado.trim();
    if (texto.isEmpty) return null;
    if (!texto.contains('://')) texto = 'http://$texto';
    final uri = Uri.tryParse(texto);
    if (uri == null || uri.scheme != 'http' || uri.host.isEmpty) return null;
    if (uri.path.isNotEmpty && uri.path != '/') return null;
    if (!_hostsLocais.contains(uri.host) && !enderecoDeRedeLocal(uri.host)) {
      return null;
    }
    final porta = uri.hasPort ? uri.port : portaPadraoLocal;
    return 'http://${uri.host}:$porta';
  }

  /// IPv4 de rede privada (Wi-Fi de casa ou da faculdade): 10.x, 172.16–31.x
  /// e 192.168.x. Só aceitos na versão de teste.
  static bool enderecoDeRedeLocal(String host) {
    final partes = host.split('.');
    if (partes.length != 4) return false;
    final n = partes.map(int.tryParse).toList();
    if (n.any((v) => v == null || v < 0 || v > 255)) return false;
    final (a, b) = (n[0]!, n[1]!);
    return a == 10 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168);
  }

  static const _hostsLocais = {'localhost', '127.0.0.1', '10.0.2.2'};

  /// Regras da configuração, separadas de [validar] para serem testáveis.
  static void validarValores({
    required String url,
    required String chave,
    bool permitirRedeLocal = false,
  }) {
    final faltando = [
      if (url.isEmpty) 'SUPABASE_URL',
      if (chave.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
    if (faltando.isNotEmpty) {
      throw StateError(
        'Configuração ausente: ${faltando.join(', ')}. '
        'Execute com --dart-define-from-file=env/web.json '
        '(veja env/exemplo.json).',
      );
    }
    // Aceitar só a chave pública impede, por engano, embutir a secret key
    // (sb_secret_...) ou a antiga service_role (JWT) no app.
    if (!chave.startsWith('sb_publishable_')) {
      throw StateError(
        'SUPABASE_PUBLISHABLE_KEY deve ser a chave pública (sb_publishable_...). '
        'Nunca use a secret key no app.',
      );
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('SUPABASE_URL inválida.');
    }
    // Sem TLS, sessão e dados trafegam abertos: só no Supabase local.
    final local =
        _hostsLocais.contains(uri.host) ||
        (permitirRedeLocal && enderecoDeRedeLocal(uri.host));
    if (uri.scheme != 'https' && !local) {
      throw StateError('SUPABASE_URL deve usar https fora do ambiente local.');
    }
  }
}
