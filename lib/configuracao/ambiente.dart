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

  /// Lança [StateError] se a configuração estiver ausente ou insegura.
  static void validar() =>
      validarValores(url: urlSupabase, chave: chavePublicaSupabase);

  static const _hostsLocais = {'localhost', '127.0.0.1', '10.0.2.2'};

  /// Regras da configuração, separadas de [validar] para serem testáveis.
  static void validarValores({required String url, required String chave}) {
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
    if (uri.scheme != 'https' && !_hostsLocais.contains(uri.host)) {
      throw StateError('SUPABASE_URL deve usar https fora do ambiente local.');
    }
  }
}
