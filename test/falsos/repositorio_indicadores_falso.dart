import 'package:agenda_nexo/dados/repositorios/repositorio_indicadores.dart';
import 'package:agenda_nexo/dominio/modelos/indicadores_agenda.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';

/// Indicadores fixos, usados SOMENTE em testes. Filtra os totais por dia
/// para o período pedido, como a função do banco.
class RepositorioIndicadoresFalso implements RepositorioIndicadores {
  RepositorioIndicadoresFalso([this.dados = IndicadoresAgenda.vazio]);

  IndicadoresAgenda dados;
  final chamadas = <String>[];
  ErroAplicativo? proximoErro;

  @override
  Future<Resultado<IndicadoresAgenda>> buscar(DateTime de, DateTime ate) async {
    chamadas.add(
      'buscar:${de.toIso8601String().substring(0, 10)}'
      ':${ate.toIso8601String().substring(0, 10)}',
    );
    final e = proximoErro;
    proximoErro = null;
    if (e != null) return Resultado.erro(e);
    return Resultado.ok(
      IndicadoresAgenda(
        porDia: [
          for (final t in dados.porDia)
            if (!t.dia.isBefore(de) && !t.dia.isAfter(ate)) t,
        ],
        porHora: dados.porHora,
        pacientesAtendidos: dados.pacientesAtendidos,
        pacientesNovos: dados.pacientesNovos,
      ),
    );
  }
}
