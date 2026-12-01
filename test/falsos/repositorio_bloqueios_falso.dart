import 'package:agenda_nexo/dados/repositorios/repositorio_bloqueios.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';

/// Bloqueios em memória, usados SOMENTE em testes. Reproduz as regras do
/// banco: validação e nenhuma sobreposição entre bloqueios.
class RepositorioBloqueiosFalso implements RepositorioBloqueios {
  RepositorioBloqueiosFalso([List<BloqueioAgenda> iniciais = const []])
    : bloqueios = [...iniciais];

  final List<BloqueioAgenda> bloqueios;
  final chamadas = <String>[];
  ErroAplicativo? proximoErro;
  var _seq = 0;

  Resultado<T>? _falha<T>() {
    final e = proximoErro;
    proximoErro = null;
    return e == null ? null : Resultado.erro(e);
  }

  Resultado<BloqueioAgenda>? _validar(DadosBloqueio d, {String? id}) {
    if (d.validar() != null) {
      return const Resultado.erro(
        ErroAplicativo(
          TipoErro.dadosInvalidos,
          'Bloqueio inválido. Revise o período e a descrição.',
        ),
      );
    }
    if (bloqueios.any((b) => b.id != id && b.sobrepoe(d.inicio, d.fim))) {
      return const Resultado.erro(
        ErroAplicativo(
          TipoErro.dadosInvalidos,
          'Já existe um bloqueio nesse período. Edite o bloqueio existente.',
        ),
      );
    }
    return null;
  }

  BloqueioAgenda _montar(String id, DadosBloqueio d) =>
      BloqueioAgenda(id: id, inicio: d.inicio, fim: d.fim, motivo: d.motivo);

  @override
  Future<Resultado<List<BloqueioAgenda>>> listar({
    DateTime? de,
    DateTime? ate,
  }) async {
    chamadas.add('listar');
    final falha = _falha<List<BloqueioAgenda>>();
    if (falha != null) return falha;
    final lista =
        bloqueios
            .where(
              (b) =>
                  (ate == null || b.inicio.isBefore(ate)) &&
                  (de == null || b.fim.isAfter(de)),
            )
            .toList()
          ..sort((a, b) => a.inicio.compareTo(b.inicio));
    return Resultado.ok(lista);
  }

  @override
  Future<Resultado<BloqueioAgenda>> criar(DadosBloqueio dados) async {
    chamadas.add('criar');
    final falha = _falha<BloqueioAgenda>() ?? _validar(dados);
    if (falha != null) return falha;
    final b = _montar('blq${++_seq}', dados);
    bloqueios.add(b);
    return Resultado.ok(b);
  }

  @override
  Future<Resultado<BloqueioAgenda>> atualizar(
    String id,
    DadosBloqueio dados,
  ) async {
    chamadas.add('atualizar:$id');
    final falha = _falha<BloqueioAgenda>() ?? _validar(dados, id: id);
    if (falha != null) return falha;
    final i = bloqueios.indexWhere((b) => b.id == id);
    if (i < 0) {
      return const Resultado.erro(
        ErroAplicativo(TipoErro.naoEncontrado, 'Bloqueio não encontrado.'),
      );
    }
    bloqueios[i] = _montar(id, dados);
    return Resultado.ok(bloqueios[i]);
  }

  @override
  Future<Resultado<void>> excluir(String id) async {
    chamadas.add('excluir:$id');
    final falha = _falha<void>();
    if (falha != null) return falha;
    final antes = bloqueios.length;
    bloqueios.removeWhere((b) => b.id == id);
    return bloqueios.length == antes
        ? const Resultado.erro(
            ErroAplicativo(TipoErro.naoEncontrado, 'Bloqueio não encontrado.'),
          )
        : const Resultado.ok(null);
  }
}
