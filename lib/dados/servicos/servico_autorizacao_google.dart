import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'servico_calendario_google.dart';

/// Obtém acesso autorizado ao Google Calendar. Os tokens ficam com o Google
/// (Google Play Services no Android; memória da página na web) e NUNCA são
/// gravados pelo app nem enviados ao Supabase.
abstract class AutorizacaoGoogle {
  /// O Client ID foi configurado neste build.
  bool get disponivel;

  Future<void> inicializar();

  /// Devolve o calendário autorizado ou `null` se não houver autorização.
  /// Com [interativo], pode abrir a tela/popup de consentimento; só deve ser
  /// chamado a partir de uma ação do usuário e ANTES de qualquer outra
  /// chamada assíncrona (o navegador bloqueia popups fora do clique).
  Future<CalendarioGoogle?> obterCalendario({required bool interativo});

  /// Descarta um token recusado pela API (401) para pedir outro.
  Future<void> descartarToken();

  /// Esquece a autorização neste aparelho (logout ou desconexão).
  Future<void> sair();
}

class AutorizacaoGoogleSignIn implements AutorizacaoGoogle {
  AutorizacaoGoogleSignIn(this._idCliente);

  final String _idCliente;
  bool _inicializado = false;
  String? _ultimoToken;

  GoogleSignIn get _google => GoogleSignIn.instance;

  /// Só fica disponível com Client ID configurado E inicialização concluída.
  @override
  bool get disponivel => _idCliente.isNotEmpty && _inicializado;

  @override
  Future<void> inicializar() async {
    if (_idCliente.isEmpty || _inicializado) return;
    // Web: o Client ID Web identifica o app. Android: o app é identificado
    // pelo pacote + SHA-1 e o Client ID Web vai como serverClientId.
    await _google.initialize(
      clientId: kIsWeb ? _idCliente : null,
      serverClientId: kIsWeb ? null : _idCliente,
    );
    _inicializado = true;
  }

  @override
  Future<CalendarioGoogle?> obterCalendario({required bool interativo}) async {
    if (!_inicializado) return null;
    const escopos = ServicoCalendarioGoogle.escopos;
    final cliente = _google.authorizationClient;
    final autorizacao =
        await cliente.authorizationForScopes(escopos) ??
        (interativo ? await cliente.authorizeScopes(escopos) : null);
    if (autorizacao == null) return null;
    _ultimoToken = autorizacao.accessToken;
    return ServicoCalendarioGoogle(autorizacao.authClient(scopes: escopos));
  }

  @override
  Future<void> descartarToken() async {
    final token = _ultimoToken;
    _ultimoToken = null;
    if (token != null && _inicializado) {
      await _google.authorizationClient.clearAuthorizationToken(
        accessToken: token,
      );
    }
  }

  @override
  Future<void> sair() async {
    await descartarToken();
    if (_inicializado) await _google.signOut();
  }
}
