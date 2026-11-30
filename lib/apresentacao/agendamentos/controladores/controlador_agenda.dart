import 'package:flutter/foundation.dart';

import '../../../nucleo/resultado.dart';
import '../../../dados/repositorios/repositorio_agendamento.dart';
import '../../../dominio/modelos/agendamento.dart';
import '../../comum/notificacao_segura.dart';

/// Agenda (RF11/RF12): carrega os agendamentos do mês visível e lista os do
/// dia selecionado.
class ControladorAgenda extends ChangeNotifier with NotificacaoSegura {
  ControladorAgenda(this._repositorio, {DateTime? hoje})
    : _diaSelecionado = _soData(hoje ?? DateTime.now()),
      _mesFocado = _soData(hoje ?? DateTime.now());

  final RepositorioAgendamento _repositorio;

  DateTime _diaSelecionado;
  DateTime _mesFocado;
  Map<DateTime, List<Agendamento>> _porDia = const {};
  bool _carregando = false;
  bool _carregou = false;
  ErroAplicativo? _erro;
  ErroAplicativo? _erroAcao;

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
    final resultado = await _repositorio.listarPeriodo(de, ate);
    if (id != _requisicao) return;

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
