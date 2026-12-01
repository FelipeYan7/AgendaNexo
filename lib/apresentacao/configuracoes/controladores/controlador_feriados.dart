import '../../../dados/repositorios/repositorio_feriados.dart';
import '../../../dominio/calendario/feriados.dart';
import '../../../dominio/modelos/feriado_personalizado.dart';
import '../../../nucleo/resultado.dart';
import '../../comum/controlador_acao.dart';

/// Cadastro de feriados do psicólogo e consulta dos nacionais por ano.
class ControladorFeriados extends ControladorAcao {
  ControladorFeriados(this._repositorio, {DateTime Function()? agora})
    : _ano = (agora ?? DateTime.now)().year;

  final RepositorioFeriados _repositorio;

  List<FeriadoPersonalizado> _personalizados = const [];
  bool _carregandoDados = false;
  bool _carregou = false;
  ErroAplicativo? _erroCarga;
  int _ano;

  List<FeriadoPersonalizado> get personalizados => _personalizados;
  bool get carregandoDados => _carregandoDados;
  bool get carregou => _carregou;
  ErroAplicativo? get erroCarga => _erroCarga;

  /// Ano exibido na lista de feriados nacionais.
  int get ano => _ano;
  List<Feriado> get nacionaisDoAno => CalendarioFeriados.nacionais(_ano);

  void mudarAno(int delta) {
    _ano += delta;
    notificar();
  }

  Future<void> carregar() async {
    if (_carregandoDados) return;
    _carregandoDados = true;
    _erroCarga = null;
    notificar();
    switch (await _repositorio.listar()) {
      case Sucesso(:final valor):
        _personalizados = valor;
        _carregou = true;
      case Falha(:final erro):
        _erroCarga = erro;
    }
    _carregandoDados = false;
    notificar();
  }

  /// Cria ([id] nulo) ou atualiza. Valida no app antes; o banco valida de
  /// novo. Recarrega a lista em caso de sucesso.
  Future<Resultado<FeriadoPersonalizado>?> salvar(
    DadosFeriado dados, {
    String? id,
  }) async {
    final mensagem = dados.validar();
    if (mensagem != null) {
      return executar<FeriadoPersonalizado>(
        () async =>
            Resultado.erro(ErroAplicativo(TipoErro.dadosInvalidos, mensagem)),
      );
    }
    final r = await executar(
      () => id == null
          ? _repositorio.criar(dados)
          : _repositorio.atualizar(id, dados),
    );
    if (r is Sucesso) await carregar();
    return r;
  }

  Future<Resultado<void>?> excluir(FeriadoPersonalizado feriado) async {
    final r = await executar(() => _repositorio.excluir(feriado.id));
    if (r is Sucesso) await carregar();
    return r;
  }
}
