import 'package:flutter/foundation.dart';

import '../../../nucleo/resultado.dart';
import '../../../dados/repositorios/repositorio_agendamento.dart';
import '../../../dados/repositorios/repositorio_bloqueios.dart';
import '../../../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../../../dados/repositorios/repositorio_feriados.dart';
import '../../../dominio/calendario/feriados.dart';
import '../../../dominio/calendario/ocupacao.dart';
import '../../../dominio/modelos/agendamento.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../dominio/modelos/configuracao_agenda.dart';
import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../dominio/modelos/feriado_personalizado.dart';
import '../../comum/notificacao_segura.dart';

/// Agenda (RF11/RF12): carrega os agendamentos do mês visível e lista os do
/// dia selecionado, junto com os feriados (nacionais e personalizados) e
/// os bloqueios da agenda e a ocupação de cada dia.
class ControladorAgenda extends ChangeNotifier with NotificacaoSegura {
  ControladorAgenda(
    this._repositorio, {
    required RepositorioFeriados feriados,
    required RepositorioBloqueios bloqueios,
    required RepositorioConfiguracaoAgenda configuracao,
    DateTime? hoje,
  }) : _repositorioFeriados = feriados,
       _repositorioBloqueios = bloqueios,
       _repositorioConfiguracao = configuracao,
       _diaSelecionado = _soData(hoje ?? DateTime.now()),
       _mesFocado = _soData(hoje ?? DateTime.now());

  final RepositorioAgendamento _repositorio;
  final RepositorioFeriados _repositorioFeriados;
  final RepositorioBloqueios _repositorioBloqueios;
  final RepositorioConfiguracaoAgenda _repositorioConfiguracao;

  DateTime _diaSelecionado;
  DateTime _mesFocado;
  Map<DateTime, List<Agendamento>> _porDia = const {};
  bool _carregando = false;
  bool _carregou = false;
  ErroAplicativo? _erro;
  ErroAplicativo? _erroAcao;
  Map<DateTime, List<Feriado>> _feriados = const {};

  /// Feriados do psicólogo, buscados uma vez por tela (mudam pouco). Nulo
  /// enquanto não carregaram com sucesso.
  List<FeriadoPersonalizado>? _personalizados;
  bool _feriadosIncompletos = false;

  /// Bloqueios do período carregado (recarregados a cada mês: mudam mais
  /// que os feriados).
  List<BloqueioAgenda> _bloqueios = const [];
  bool _bloqueiosIncompletos = false;

  /// Jornada, limites das cores e regra de feriados, buscados uma vez por
  /// tela. Nulo enquanto não carregou: a ocupação não é exibida.
  ConfiguracaoAgenda? _configuracao;

  /// Evita aplicar uma resposta antiga quando o usuário troca de mês rápido.
  int _requisicao = 0;

  DateTime get diaSelecionado => _diaSelecionado;
  DateTime get mesFocado => _mesFocado;
  bool get carregando => _carregando;
  bool get carregou => _carregou;
  ErroAplicativo? get erro => _erro;

  /// Erro da última exclusão feita pela lista (exibido uma vez).
  ErroAplicativo? get erroAcao => _erroAcao;

  static DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Agendamentos do dia, em ordem de horário (usado também pelos
  /// marcadores do calendário).
  List<Agendamento> doDia(DateTime dia) => _porDia[_soData(dia)] ?? const [];

  List<Agendamento> get doDiaSelecionado => doDia(_diaSelecionado);

  /// Feriados do dia (nacionais, facultativos e personalizados).
  List<Feriado> feriadosDo(DateTime dia) => _feriados[_soData(dia)] ?? const [];

  List<Feriado> get feriadosDoDiaSelecionado => feriadosDo(_diaSelecionado);

  /// Verdadeiro se os feriados personalizados não puderam ser carregados:
  /// a agenda mostra só os nacionais e avisa.
  bool get feriadosIncompletos => _feriadosIncompletos;

  /// Bloqueios com alguma parte no [dia], em ordem de início.
  List<BloqueioAgenda> bloqueiosDo(DateTime dia) => [
    for (final b in _bloqueios)
      if (b.trechoNoDia(dia) != null) b,
  ];

  List<BloqueioAgenda> get bloqueiosDoDiaSelecionado =>
      bloqueiosDo(_diaSelecionado);

  /// Verdadeiro se os bloqueios não puderam ser carregados (a agenda
  /// avisa; o banco continua recusando horários bloqueados).
  bool get bloqueiosIncompletos => _bloqueiosIncompletos;

  /// Limites das cores, ou `null` se a configuração não carregou.
  LimitesOcupacao? get limites => _configuracao?.limites;

  /// Verdadeiro se a configuração da agenda não pôde ser carregada (a
  /// ocupação não é exibida, em vez de ser calculada com dados errados).
  bool get ocupacaoIndisponivel => _carregou && _configuracao == null;

  /// Ocupação do [dia] (minutos agendados ÷ capacidade da jornada), ou
  /// `null` se a configuração não carregou.
  OcupacaoDia? ocupacaoDo(DateTime dia) {
    final configuracao = _configuracao;
    if (configuracao == null) return null;
    return CalculoOcupacao.doDia(
      dia: _soData(dia),
      configuracao: configuracao,
      feriados: feriadosDo(dia),
      bloqueios: bloqueiosDo(dia),
      agendamentos: doDia(dia),
    );
  }

  OcupacaoDia? get ocupacaoDoDiaSelecionado => ocupacaoDo(_diaSelecionado);

  /// Busca o mês focado com uma semana de margem, cobrindo os dias de meses
  /// vizinhos que aparecem na grade do calendário.
  Future<void> carregar() async {
    final id = ++_requisicao;
    _carregando = true;
    _erro = null;
    notificar();

    final de = DateTime(
      _mesFocado.year,
      _mesFocado.month,
    ).subtract(const Duration(days: 7));
    final ate = DateTime(
      _mesFocado.year,
      _mesFocado.month + 1,
    ).add(const Duration(days: 7));
    final (resultado, _, bloqueios, _) = await (
      _repositorio.listarPeriodo(de, ate),
      _carregarPersonalizados(),
      _repositorioBloqueios.listar(de: de, ate: ate),
      _carregarConfiguracao(),
    ).wait;
    if (id != _requisicao) return;
    switch (bloqueios) {
      case Sucesso(:final valor):
        _bloqueios = valor;
        _bloqueiosIncompletos = false;
      case Falha():
        _bloqueiosIncompletos = true;
    }
    _feriados = CalendarioFeriados.noPeriodo(
      de,
      ate,
      _personalizados ?? const [],
    );

    switch (resultado) {
      case Sucesso(:final valor):
        final mapa = <DateTime, List<Agendamento>>{};
        for (final a in valor) {
          mapa.putIfAbsent(_soData(a.inicio), () => []).add(a);
        }
        _porDia = mapa;
        _carregou = true;
      case Falha(:final erro):
        _erro = erro;
    }
    _carregando = false;
    notificar();
  }

  /// Uma falha aqui não impede a agenda: só a ocupação deixa de aparecer.
  Future<void> _carregarConfiguracao() async {
    if (_configuracao != null) return;
    if (await _repositorioConfiguracao.buscar() case Sucesso(:final valor)) {
      _configuracao = valor;
    }
  }

  /// Uma falha aqui não impede a agenda: segue com os feriados nacionais.
  Future<void> _carregarPersonalizados() async {
    if (_personalizados != null) return;
    switch (await _repositorioFeriados.listar()) {
      case Sucesso(:final valor):
        _personalizados = valor;
        _feriadosIncompletos = false;
      case Falha():
        _feriadosIncompletos = true;
    }
  }

  void selecionarDia(DateTime dia) {
    _diaSelecionado = _soData(dia);
    _mesFocado = _diaSelecionado;
    notificar();
  }

  /// Troca de página no calendário: recarrega se mudou o mês.
  Future<void> mudarMes(DateTime focado) async {
    final mudou =
        focado.year != _mesFocado.year || focado.month != _mesFocado.month;
    _mesFocado = _soData(focado);
    if (mudou) await carregar();
  }

  Future<bool> excluir(Agendamento a) async {
    _erroAcao = null;
    final r = await _repositorio.excluir(a);
    if (r case Falha(:final erro)) {
      _erroAcao = erro;
      notificar();
      return false;
    }
    await carregar();
    return true;
  }
}
