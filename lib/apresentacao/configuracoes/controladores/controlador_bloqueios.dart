import '../../../dados/repositorios/repositorio_agendamento.dart';
import '../../../dados/repositorios/repositorio_bloqueios.dart';
import '../../../dominio/modelos/agendamento.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../nucleo/resultado.dart';
import '../../comum/controlador_acao.dart';

/// Cadastro de bloqueios da agenda. Atendimentos já marcados no período
/// nunca são cancelados: a tela só avisa e lista.
class ControladorBloqueios extends ControladorAcao {
  ControladorBloqueios(
    this._repositorio,
    this._agendamentos, {
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  final RepositorioBloqueios _repositorio;
  final RepositorioAgendamento _agendamentos;
  final DateTime Function() _agora;

  /// Um atendimento dura no máximo 12 h (constraint do banco): buscar a
  /// partir de 12 h antes do bloqueio pega todos que o invadem.
  static const _margem = Duration(hours: 12);

  List<BloqueioAgenda> _bloqueios = const [];
  Map<String, List<Agendamento>> _atendimentos = const {};
  bool _carregandoDados = false;
  bool _carregou = false;
  ErroAplicativo? _erroCarga;

  bool get carregandoDados => _carregandoDados;
  bool get carregou => _carregou;
  ErroAplicativo? get erroCarga => _erroCarga;

  /// Em andamento ou futuros, do mais próximo ao mais distante.
  List<BloqueioAgenda> get vigentes {
    final agora = _agora();
    return [
      for (final b in _bloqueios)
        if (b.fim.isAfter(agora)) b,
    ];
  }

  /// Já terminados, do mais recente ao mais antigo.
  List<BloqueioAgenda> get encerrados {
    final agora = _agora();
    return [
      for (final b in _bloqueios.reversed)
        if (!b.fim.isAfter(agora)) b,
    ];
  }

  /// Atendimentos marcados dentro de um bloqueio vigente (mantidos).
  List<Agendamento> atendimentosNo(BloqueioAgenda b) =>
      _atendimentos[b.id] ?? const [];

  static List<Agendamento> _dentro(
    List<Agendamento> lista,
    DateTime inicio,
    DateTime fim,
  ) => [
    for (final a in lista)
      if (a.status == StatusAgendamento.agendado &&
          a.inicio.isBefore(fim) &&
          inicio.isBefore(a.fim))
        a,
  ];

  Future<void> carregar() async {
    if (_carregandoDados) return;
    _carregandoDados = true;
    _erroCarga = null;
    notificar();
    switch (await _repositorio.listar()) {
      case Sucesso(:final valor):
        _bloqueios = valor;
        _carregou = true;
        await _carregarAtendimentos();
      case Falha(:final erro):
        _erroCarga = erro;
    }
    _carregandoDados = false;
    notificar();
  }

  /// Uma falha aqui não impede a tela: só deixa de mostrar o aviso.
  Future<void> _carregarAtendimentos() async {
    final lista = vigentes;
    _atendimentos = const {};
    if (lista.isEmpty) return;
    final de = lista.first.inicio.subtract(_margem);
    final ate = lista.map((b) => b.fim).reduce((a, b) => a.isAfter(b) ? a : b);
    if (await _agendamentos.listarPeriodo(de, ate) case Sucesso(:final valor)) {
      _atendimentos = {
        for (final b in lista)
          if (_dentro(valor, b.inicio, b.fim) case final doBloqueio
              when doBloqueio.isNotEmpty)
            b.id: doBloqueio,
      };
    }
  }

  /// Atendimentos marcados no período de [dados] (para o aviso do
  /// formulário). Lista vazia se a consulta falhar.
  Future<List<Agendamento>> atendimentosNoPeriodo(DadosBloqueio dados) async {
    if (dados.validar() != null) return const [];
    final r = await _agendamentos.listarPeriodo(
      dados.inicio.subtract(_margem),
      dados.fim,
    );
    return r is Sucesso<List<Agendamento>>
        ? _dentro(r.valor, dados.inicio, dados.fim)
        : const [];
  }

  /// Cria ([id] nulo) ou atualiza. Valida no app antes (inclusive a
  /// sobreposição com os bloqueios carregados); o banco valida de novo.
  Future<Resultado<BloqueioAgenda>?> salvar(
    DadosBloqueio dados, {
    String? id,
  }) async {
    final mensagem =
        dados.validar() ??
        (_bloqueios.any(
              (b) => b.id != id && b.sobrepoe(dados.inicio, dados.fim),
            )
            ? 'Já existe um bloqueio nesse período. Edite o bloqueio existente.'
            : null);
    if (mensagem != null) {
      return executar<BloqueioAgenda>(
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

  Future<Resultado<void>?> excluir(BloqueioAgenda bloqueio) async {
    final r = await executar(() => _repositorio.excluir(bloqueio.id));
    if (r is Sucesso) await carregar();
    return r;
  }
}
