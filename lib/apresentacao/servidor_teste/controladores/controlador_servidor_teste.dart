import '../../../configuracao/ambiente.dart';
import '../../../nucleo/resultado.dart';
import '../../comum/controlador_acao.dart';

/// Primeira abertura da versão de teste: valida o endereço digitado,
/// confere se o Supabase responde nele e o salva no aparelho.
class ControladorServidorTeste extends ControladorAcao {
  ControladorServidorTeste({required this.testar, required this.salvar});

  /// Verdadeiro se houver um Supabase respondendo na URL.
  final Future<bool> Function(String url) testar;
  final Future<void> Function(String url) salvar;

  String _digitado = '';

  void alterar(String texto) => alterarCampo(() => _digitado = texto);

  /// Devolve a URL salva, ou `null` se inválida ou sem resposta (o erro
  /// fica em [erro]).
  Future<String?> confirmar() async {
    final url = Ambiente.urlDoServidorLocal(_digitado);
    final r = await executar<String>(() async {
      if (url == null) {
        return const Resultado.erro(
          ErroAplicativo(
            TipoErro.dadosInvalidos,
            'Endereço inválido. Use o IP do computador na rede Wi-Fi, '
            'por exemplo 192.168.0.15 (a porta 54321 é a padrão).',
          ),
        );
      }
      if (!await testar(url)) {
        return Resultado.erro(
          ErroAplicativo(
            TipoErro.semConexao,
            'Não foi possível conectar a $url. Confira se o Supabase está '
            'rodando no computador, se o celular está na mesma rede Wi-Fi e '
            'se o firewall do computador libera a porta.',
          ),
        );
      }
      await salvar(url);
      return Resultado.ok(url);
    });
    return r is Sucesso<String> ? r.valor : null;
  }
}
