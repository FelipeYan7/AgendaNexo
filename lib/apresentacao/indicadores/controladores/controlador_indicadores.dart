import 'package:flutter/foundation.dart';

import '../../../dados/repositorios/repositorio_bloqueios.dart';
import '../../../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../../../dados/repositorios/repositorio_feriados.dart';
import '../../../dados/repositorios/repositorio_indicadores.dart';
import '../../../dominio/calendario/resumo_indicadores.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../dominio/modelos/configuracao_agenda.dart';
import '../../../dominio/modelos/feriado_personalizado.dart';
import '../../../dominio/modelos/limites_ocupacao.dart';
import '../../../nucleo/resultado.dart';
import '../../comum/notificacao_segura.dart';

/// Indicadores da agenda (RF03) de um mês, com dados reais do Supabase.
///
/// Os totais vêm agregados do banco; a ocupação usa a configuração, os
/// feriados e os bloqueios, com a mesma regra da agenda. Se algum desses
/// apoios falhar, os demais indicadores continuam e a tela avisa.
class ControladorIndicadores extends ChangeNotifier with NotificacaoSegura {
  ControladorIndicadores({
    required this._indicadores,
    required this._configuracao,
    required this._feriados,
    required this._bloqueios,
    DateTime Function()? agora,
  }) {
    final hoje = (agora ?? DateTime.now)();
    _mes = DateTime(hoje.year, hoje.month);
  }

  final RepositorioIndicadores _indicadores;
  final RepositorioConfiguracaoAgenda _configuracao;
  final RepositorioFeriados _feriados;
  final RepositorioBloqueios _bloqueios;

  late DateTime _mes;
  ResumoIndicadores? _resumo;
  LimitesOcupacao? _limites;
  bool _carregando = false;
  ErroAplicativo? _erro;
  bool _ocupacaoIndisponivel = false;
  bool _feriadosIncompletos = false;
  bool _bloqueiosIncompletos = false;
  int _requisicao = 0;

  /// Primeiro dia do mês exibido.
  DateTime get mes => _mes;
  DateTime get de => _mes;
  DateTime get ate => DateTime(_mes.year, _mes.month + 1, 0);

  ResumoIndicadores? get resumo => _resumo;
  LimitesOcupacao? get limites => _limites;
  bool get carregando => _carregando;
  ErroAplicativo? get erro => _erro;

  /// A configuração da agenda não carregou: sem ocupação.
  bool get ocupacaoIndisponivel => _ocupacaoIndisponivel;

  /// A ocupação foi calculada sem os feriados cadastrados ou sem os
  /// bloqueios (falha ao buscá-los).
  bool get ocupacaoAproximada => _feriadosIncompletos || _bloqueiosIncompletos;

  Future<void> mudarMes(int delta) {
    _mes = DateTime(_mes.year, _mes.month + delta);
    // Não mostra os números do mês anterior sob o nome do novo mês.
    _resumo = null;
    return carregar();
  }

  Future<void> carregar() async {
    final id = ++_requisicao;
    _carregando = true;
    _erro = null;
    notificar();

    final de = this.de;
    final ate = this.ate;
    final (indicadores, configuracao, feriados, bloqueios) = await (
      _indicadores.buscar(de, ate),
      _configuracao.buscar(),
      _feriados.listar(),
      _bloqueios.listar(
        de: de,
        ate: DateTime(ate.year, ate.month, ate.day + 1),
      ),
    ).wait;
    if (id != _requisicao) return;

    switch (indicadores) {
      case Falha(:final erro):
        _erro = erro;
        _resumo = null;
      case Sucesso(:final valor):
        final ConfiguracaoAgenda? config =
            configuracao is Sucesso<ConfiguracaoAgenda>
            ? configuracao.valor
            : null;
        final List<FeriadoPersonalizado> personalizados =
            feriados is Sucesso<List<FeriadoPersonalizado>>
            ? feriados.valor
            : const [];
        final List<BloqueioAgenda> listaBloqueios =
            bloqueios is Sucesso<List<BloqueioAgenda>>
            ? bloqueios.valor
            : const [];
        _limites = config?.limites;
        _ocupacaoIndisponivel = config == null;
        _feriadosIncompletos = feriados is Falha;
        _bloqueiosIncompletos = bloqueios is Falha;
        _resumo = ResumoIndicadores.calcular(
          de: de,
          ate: ate,
          indicadores: valor,
          configuracao: config,
          personalizados: personalizados,
          bloqueios: listaBloqueios,
        );
    }
    _carregando = false;
    notificar();
  }
}
