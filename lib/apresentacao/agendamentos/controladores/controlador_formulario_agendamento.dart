import '../../../nucleo/resultado.dart';
import '../../../dados/repositorios/repositorio_agendamento.dart';
import '../../../dados/repositorios/repositorio_bloqueios.dart';
import '../../../dados/repositorios/repositorio_feriados.dart';
import '../../../dados/repositorios/repositorio_paciente.dart';
import '../../../dominio/calendario/feriados.dart';
import '../../../dominio/modelos/agendamento.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../dominio/modelos/feriado_personalizado.dart';
import '../../../dominio/modelos/paciente.dart';
import '../../comum/controlador_acao.dart';

typedef Horario = ({int hora, int minuto});

/// Formulário de agendamento (RF01, RF04–RF10): cria ou edita, na mesma
/// tela, escolhendo um paciente existente ou recém-cadastrado.
class ControladorFormularioAgendamento extends ControladorAcao {
  ControladorFormularioAgendamento(
    this._agendamentos,
    this._pacientes, {
    required this._feriados,
    required this._bloqueios,
    this.agendamentoId,
    Agendamento? inicial,
    DateTime? diaInicial,
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now,
       _original = inicial {
    final base = inicial?.inicio ?? diaInicial ?? _agora();
    _data = DateTime(base.year, base.month, base.day);
    if (inicial != null) _aplicar(inicial);
  }

  final RepositorioAgendamento _agendamentos;
  final RepositorioPaciente _pacientes;
  final RepositorioFeriados _feriados;
  final RepositorioBloqueios _bloqueios;
  final DateTime Function() _agora;
  final String? agendamentoId;

  /// Durações oferecidas, em minutos (50 é a sessão mais comum).
  static const duracoesPadrao = [30, 40, 45, 50, 60, 90, 120];

  Agendamento? _original;
  List<Paciente> _listaPacientes = const [];
  List<FeriadoPersonalizado> _personalizados = const [];
  List<BloqueioAgenda> _listaBloqueios = const [];
  bool _carregandoDados = false;
  ErroAplicativo? _erroCarga;

  // Campos do formulário: alterados só pelos métodos `escolher...`, que
  // notificam a tela.
  Paciente? _paciente;
  late DateTime _data;
  Horario? _horario;
  int _duracaoMinutos = 50;
  StatusAgendamento _status = StatusAgendamento.agendado;

  Paciente? get paciente => _paciente;
  Horario? get horario => _horario;
  int get duracaoMinutos => _duracaoMinutos;
  StatusAgendamento get status => _status;

  bool get edicao => agendamentoId != null;
  Agendamento? get original => _original;
  bool get carregandoDados => _carregandoDados;
  ErroAplicativo? get erroCarga => _erroCarga;
  DateTime get data => _data;
  DateTime get hoje {
    final a = _agora();
    return DateTime(a.year, a.month, a.day);
  }

  /// Pacientes ativos para escolha; na edição, inclui o paciente atual
  /// mesmo que tenha sido desativado.
  List<Paciente> get pacientesDisponiveis => [
    for (final p in _listaPacientes)
      if (p.ativo || p.id == _original?.pacienteId) p,
  ];

  /// Feriados na data escolhida. Só geram aviso: o agendamento continua
  /// permitido (decisão do usuário).
  List<Feriado> get feriadosNaData =>
      CalendarioFeriados.noPeriodo(_data, _data, _personalizados)[_data] ??
      const [];

  /// Bloqueios com alguma parte na data escolhida (informativo; o horário
  /// é validado em [validar]).
  List<BloqueioAgenda> get bloqueiosNaData => [
    for (final b in _listaBloqueios)
      if (b.trechoNoDia(_data) != null) b,
  ];

  List<int> get duracoes =>
      {...duracoesPadrao, _duracaoMinutos}.toList()..sort();

  DateTime? get inicio => _horario == null
      ? null
      : DateTime(
          _data.year,
          _data.month,
          _data.day,
          _horario!.hora,
          _horario!.minuto,
        );

  DateTime? get fim => inicio?.add(Duration(minutes: _duracaoMinutos));

  void _aplicar(Agendamento a) {
    _original = a;
    _paciente = a.paciente;
    _data = DateTime(a.inicio.year, a.inicio.month, a.inicio.day);
    _horario = (hora: a.inicio.hour, minuto: a.inicio.minute);
    _duracaoMinutos = a.duracao.inMinutes;
    _status = a.status;
  }

  Future<void> carregar() async {
    if (_carregandoDados) return;
    _carregandoDados = true;
    _erroCarga = null;
    notificar();

    if (edicao && _original == null) {
      switch (await _agendamentos.buscar(agendamentoId!)) {
        case Sucesso(:final valor):
          _aplicar(valor);
        case Falha(:final erro):
          _erroCarga = erro;
      }
    }
    if (_erroCarga == null) {
      // Feriados personalizados: falha não impede agendar; o aviso fica
      // só com os nacionais.
      // Bloqueios: falha não impede o formulário; o banco recusa o horário
      // bloqueado de qualquer forma.
      final (pacientes, feriados, bloqueios) = await (
        _pacientes.listar(),
        _feriados.listar(),
        _bloqueios.listar(de: hoje),
      ).wait;
      if (feriados case Sucesso(:final valor)) _personalizados = valor;
      if (bloqueios case Sucesso(:final valor)) _listaBloqueios = valor;
      switch (pacientes) {
        case Sucesso(:final valor):
          _listaPacientes = valor;
        case Falha(:final erro):
          _erroCarga = erro;
      }
    }
    _carregandoDados = false;
    notificar();
  }

  void escolherPaciente(Paciente p) => alterarCampo(() {
    _paciente = p;
    if (!_listaPacientes.any((x) => x.id == p.id)) {
      _listaPacientes = [..._listaPacientes, p];
    }
  });

  void escolherData(DateTime d) =>
      alterarCampo(() => _data = DateTime(d.year, d.month, d.day));

  void escolherHorario(Horario h) => alterarCampo(() => _horario = h);

  void escolherDuracao(int minutos) =>
      alterarCampo(() => _duracaoMinutos = minutos);

  void escolherStatus(StatusAgendamento s) => alterarCampo(() => _status = s);

  /// RN02 vale para novos agendamentos e para reagendamentos; editar só o
  /// status de um atendimento passado (ex.: "Realizado") é permitido.
  bool get _inicioAlterado => _original == null || inicio != _original!.inicio;

  /// Mesma regra do trigger do banco: o bloqueio impede criar, mover ou
  /// reativar; mudar só a situação de quem já estava no período é permitido.
  bool get _ocupaNovoHorario {
    final o = _original;
    return _status == StatusAgendamento.agendado &&
        (o == null ||
            inicio != o.inicio ||
            fim != o.fim ||
            o.status != StatusAgendamento.agendado);
  }

  /// Validação no app (o banco valida de novo). Retorna a primeira
  /// mensagem de erro ou `null`.
  String? validar() {
    if (_paciente == null) return 'Escolha o paciente.';
    final i = inicio;
    if (i == null) return 'Escolha o horário.';
    if (_inicioAlterado && i.isBefore(_agora())) {
      return 'Escolha uma data e um horário futuros.';
    }
    if (_ocupaNovoHorario) {
      final f = fim!;
      for (final b in _listaBloqueios) {
        if (b.sobrepoe(i, f)) {
          final motivo = b.motivo == null ? '' : ' — ${b.motivo}';
          return 'Esse horário está bloqueado na agenda$motivo. '
              'Escolha outro horário.';
        }
      }
    }
    return null;
  }

  Future<Resultado<Agendamento>?> salvar() async {
    final mensagem = validar();
    if (mensagem != null) {
      return executar<Agendamento>(
        () async =>
            Resultado.erro(ErroAplicativo(TipoErro.dadosInvalidos, mensagem)),
      );
    }
    final dados = DadosAgendamento(
      pacienteId: _paciente!.id,
      inicio: inicio!,
      fim: fim!,
      status: _status,
    );
    final resultado = await executar(
      () => edicao
          ? _agendamentos.atualizar(agendamentoId!, dados)
          : _agendamentos.criar(dados),
    );
    if (resultado case Sucesso(:final valor)) _original = valor;
    return resultado;
  }

  Future<Resultado<void>?> excluir() async {
    final atual = _original;
    if (atual == null) return null;
    return executar(() => _agendamentos.excluir(atual));
  }
}
