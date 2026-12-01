import 'dart:math';

import '../../../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../../../dominio/modelos/configuracao_agenda.dart';
import '../../../dominio/modelos/jornada.dart';
import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../nucleo/resultado.dart';
import '../../comum/controlador_acao.dart';

/// Edição da configuração da agenda: jornada por dia, limites de ocupação,
/// localidade e fuso. As alterações ficam em memória até "Salvar".
class ControladorConfiguracaoAgenda extends ControladorAcao {
  ControladorConfiguracaoAgenda(this._repositorio);

  final RepositorioConfiguracaoAgenda _repositorio;

  ConfiguracaoAgenda _original = ConfiguracaoAgenda.padrao;
  ConfiguracaoAgenda _atual = ConfiguracaoAgenda.padrao;
  bool _carregandoDados = false;
  bool _carregou = false;
  ErroAplicativo? _erroCarga;

  ConfiguracaoAgenda get configuracao => _atual;
  bool get carregandoDados => _carregandoDados;
  bool get carregou => _carregou;
  ErroAplicativo? get erroCarga => _erroCarga;

  /// Há alterações ainda não salvas.
  bool get alterado => _atual != _original;

  /// Primeira regra violada pela configuração em edição, ou `null`.
  String? get erroValidacao => _atual.validar();

  Future<void> carregar() async {
    if (_carregandoDados) return;
    _carregandoDados = true;
    _erroCarga = null;
    notificar();
    switch (await _repositorio.buscar()) {
      case Sucesso(:final valor):
        _original = _atual = valor;
        _carregou = true;
      case Falha(:final erro):
        _erroCarga = erro;
    }
    _carregandoDados = false;
    notificar();
  }

  // --------------------------------------------------------------- jornada
  void _alterarDia(int dia, List<IntervaloJornada> intervalos) {
    final ordenados = [...intervalos]..sort((a, b) => a.inicio - b.inicio);
    alterarCampo(
      () => _atual = _atual.copiarCom(
        jornada: _atual.jornada.comIntervalos(dia, ordenados),
      ),
    );
  }

  /// Liga o dia com um intervalo inicial (08:00–12:00) ou desliga, removendo
  /// todos os intervalos.
  void definirAtendimento(int dia, {required bool atende}) =>
      _alterarDia(dia, atende ? const [IntervaloJornada(480, 720)] : const []);

  /// Acrescenta 1 hora logo após o último intervalo do dia. Devolve `false`
  /// se não houver espaço ou se o dia já tiver o máximo de intervalos.
  bool adicionarIntervalo(int dia) {
    final atuais = _atual.jornada.intervalosDo(dia);
    if (atuais.length >= JornadaSemanal.maximoIntervalosPorDia) return false;
    final inicio = atuais.isEmpty ? 480 : atuais.last.fim;
    if (inicio >= 1440) return false;
    _alterarDia(dia, [
      ...atuais,
      IntervaloJornada(inicio, min(inicio + 60, 1440)),
    ]);
    return true;
  }

  void alterarIntervalo(int dia, int indice, IntervaloJornada novo) {
    final intervalos = [..._atual.jornada.intervalosDo(dia)];
    intervalos[indice] = novo;
    _alterarDia(dia, intervalos);
  }

  void removerIntervalo(int dia, int indice) {
    final intervalos = [..._atual.jornada.intervalosDo(dia)]..removeAt(indice);
    _alterarDia(dia, intervalos);
  }

  /// Copia os horários de [dia] para os demais dias úteis (segunda a sexta).
  void repetirNosDiasUteis(int dia) {
    final origem = _atual.jornada.intervalosDo(dia);
    var jornada = _atual.jornada;
    for (final d in [1, 2, 3, 4, 5]) {
      jornada = jornada.comIntervalos(d, origem);
    }
    alterarCampo(() => _atual = _atual.copiarCom(jornada: jornada));
  }

  // ---------------------------------------------------- demais configurações
  void definirLimites(LimitesOcupacao limites) =>
      alterarCampo(() => _atual = _atual.copiarCom(limites: limites));

  void definirUf(String? uf) =>
      alterarCampo(() => _atual = _atual.copiarCom(uf: () => uf));

  void definirMunicipio(String texto) {
    final municipio = texto.trim().isEmpty ? null : texto;
    alterarCampo(() => _atual = _atual.copiarCom(municipio: () => municipio));
  }

  void definirFuso(String fuso) =>
      alterarCampo(() => _atual = _atual.copiarCom(fuso: fuso));

  void definirFeriadosIndisponiveis(bool valor) => alterarCampo(
    () => _atual = _atual.copiarCom(feriadosIndisponiveis: valor),
  );

  /// Valida no app (retorno imediato) e grava; o banco valida de novo.
  Future<Resultado<ConfiguracaoAgenda>?> salvar() async {
    final mensagem = erroValidacao;
    if (mensagem != null) {
      return executar<ConfiguracaoAgenda>(
        () async =>
            Resultado.erro(ErroAplicativo(TipoErro.dadosInvalidos, mensagem)),
      );
    }
    final resultado = await executar(() => _repositorio.salvar(_atual));
    if (resultado case Sucesso(:final valor)) {
      _original = _atual = valor;
      notificar();
    }
    return resultado;
  }
}
