import '../../../nucleo/resultado.dart';
import '../../../dados/repositorios/repositorio_paciente.dart';
import '../../../dominio/modelos/paciente.dart';
import '../../comum/controlador_acao.dart';

/// Formulário de paciente: cria (sem [pacienteId]) ou edita um existente.
class ControladorFormularioPaciente extends ControladorAcao {
  ControladorFormularioPaciente(
    this._repositorio, {
    this.pacienteId,
    Paciente? inicial,
  }) : _paciente = inicial;

  final RepositorioPaciente _repositorio;
  final String? pacienteId;

  Paciente? _paciente;
  ErroAplicativo? _erroCarga;
  bool _carregandoDados = false;

  bool get edicao => pacienteId != null;
  Paciente? get paciente => _paciente;

  /// Falha ao buscar o paciente (ex.: link aberto direto no navegador para
  /// um paciente excluído).
  ErroAplicativo? get erroCarga => _erroCarga;
  bool get carregandoDados => _carregandoDados;

  /// Na edição sem dados iniciais (ex.: página recarregada na web), busca o
  /// paciente pelo id.
  Future<void> carregar() async {
    if (!edicao || _paciente != null || _carregandoDados) return;
    _carregandoDados = true;
    _erroCarga = null;
    notificar();

    final resultado = await _repositorio.buscar(pacienteId!);
    switch (resultado) {
      case Sucesso(:final valor):
        _paciente = valor;
      case Falha(:final erro):
        _erroCarga = erro;
    }
    _carregandoDados = false;
    notificar();
  }

  Future<Resultado<Paciente>?> salvar({
    required String nome,
    required String telefone,
    String? email,
  }) async {
    final dados = DadosPaciente(nome: nome, telefone: telefone, email: email);
    final resultado = await executar(
      () => edicao
          ? _repositorio.atualizar(pacienteId!, dados)
          : _repositorio.criar(dados),
    );
    if (resultado case Sucesso(:final valor)) _paciente = valor;
    return resultado;
  }

  Future<Resultado<Paciente>?> alternarAtivo() async {
    final atual = _paciente;
    if (atual == null) return null;
    final resultado = await executar(
      () => _repositorio.definirAtivo(atual.id, ativo: !atual.ativo),
    );
    if (resultado case Sucesso(:final valor)) {
      _paciente = valor;
      notificar();
    }
    return resultado;
  }

  Future<Resultado<void>?> excluir() async {
    final atual = _paciente;
    if (atual == null) return null;
    return executar(() => _repositorio.excluir(atual.id));
  }
}
