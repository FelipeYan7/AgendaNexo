import 'package:agenda_nexo/dados/repositorios/repositorio_configuracao_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/configuracao_agenda.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';

/// Configuração em memória, usada SOMENTE em testes. Recusa configurações
/// inválidas como o banco (constraints de `configuracoes_agenda`).
class RepositorioConfiguracaoAgendaFalso
    implements RepositorioConfiguracaoAgenda {
  RepositorioConfiguracaoAgendaFalso([this.salva]);

  /// Configuração gravada; `null` = o psicólogo nunca salvou.
  ConfiguracaoAgenda? salva;
  final chamadas = <String>[];
  ErroAplicativo? proximoErro;

  Resultado<T>? _falha<T>() {
    final e = proximoErro;
    proximoErro = null;
    return e == null ? null : Resultado.erro(e);
  }

  @override
  Future<Resultado<ConfiguracaoAgenda>> buscar() async {
    chamadas.add('buscar');
    return _falha() ?? Resultado.ok(salva ?? ConfiguracaoAgenda.padrao);
  }

  @override
  Future<Resultado<ConfiguracaoAgenda>> salvar(
    ConfiguracaoAgenda configuracao,
  ) async {
    chamadas.add('salvar');
    final falha = _falha<ConfiguracaoAgenda>();
    if (falha != null) return falha;
    if (configuracao.validar() != null) {
      return const Resultado.erro(
        ErroAplicativo(TipoErro.dadosInvalidos, 'Configuração inválida.'),
      );
    }
    salva = configuracao;
    return Resultado.ok(configuracao);
  }
}
