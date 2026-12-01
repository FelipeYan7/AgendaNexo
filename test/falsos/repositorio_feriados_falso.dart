import 'package:agenda_nexo/dados/repositorios/repositorio_feriados.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';

/// Feriados personalizados em memória, usados SOMENTE em testes. Reproduz
/// as regras do banco: validação e um feriado por dia.
class RepositorioFeriadosFalso implements RepositorioFeriados {
  RepositorioFeriadosFalso([List<FeriadoPersonalizado> iniciais = const []])
    : feriados = [...iniciais];

  final List<FeriadoPersonalizado> feriados;
  final chamadas = <String>[];
  ErroAplicativo? proximoErro;
  var _seq = 0;

  Resultado<T>? _falha<T>() {
    final e = proximoErro;
    proximoErro = null;
    return e == null ? null : Resultado.erro(e);
  }

  bool _mesmoDia(FeriadoPersonalizado f, DadosFeriado d) => d.data != null
      ? f.data == d.data
      : f.data == null && f.dia == d.dia && f.mes == d.mes;

  FeriadoPersonalizado _montar(String id, DadosFeriado d) =>
      FeriadoPersonalizado(
        id: id,
        nome: d.nome,
        abrangencia: d.abrangencia,
        data: d.data,
        dia: d.dia,
        mes: d.mes,
      );

  Resultado<FeriadoPersonalizado>? _validar(DadosFeriado d, {String? id}) {
    if (d.validar() != null) {
      return const Resultado.erro(
        ErroAplicativo(TipoErro.dadosInvalidos, 'Feriado inválido.'),
      );
    }
    if (feriados.any((f) => f.id != id && _mesmoDia(f, d))) {
      return const Resultado.erro(
        ErroAplicativo(
          TipoErro.dadosInvalidos,
          'Já existe um feriado cadastrado nesse dia.',
        ),
      );
    }
    return null;
  }

  @override
  Future<Resultado<List<FeriadoPersonalizado>>> listar() async {
    chamadas.add('listar');
    return _falha() ?? Resultado.ok([...feriados]);
  }

  @override
  Future<Resultado<FeriadoPersonalizado>> criar(DadosFeriado dados) async {
    chamadas.add('criar:${dados.nome}');
    final falha = _falha<FeriadoPersonalizado>() ?? _validar(dados);
    if (falha != null) return falha;
    final f = _montar('fer${++_seq}', dados);
    feriados.add(f);
    return Resultado.ok(f);
  }

  @override
  Future<Resultado<FeriadoPersonalizado>> atualizar(
    String id,
    DadosFeriado dados,
  ) async {
    chamadas.add('atualizar:$id:${dados.nome}');
    final falha = _falha<FeriadoPersonalizado>() ?? _validar(dados, id: id);
    if (falha != null) return falha;
    final i = feriados.indexWhere((f) => f.id == id);
    if (i < 0) {
      return const Resultado.erro(
        ErroAplicativo(TipoErro.naoEncontrado, 'Feriado não encontrado.'),
      );
    }
    feriados[i] = _montar(id, dados);
    return Resultado.ok(feriados[i]);
  }

  @override
  Future<Resultado<void>> excluir(String id) async {
    chamadas.add('excluir:$id');
    final falha = _falha<void>();
    if (falha != null) return falha;
    final antes = feriados.length;
    feriados.removeWhere((f) => f.id == id);
    return feriados.length == antes
        ? const Resultado.erro(
            ErroAplicativo(TipoErro.naoEncontrado, 'Feriado não encontrado.'),
          )
        : const Resultado.ok(null);
  }
}
