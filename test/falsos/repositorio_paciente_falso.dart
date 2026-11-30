import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_paciente.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';

/// Implementação em memória de [RepositorioPaciente], usada SOMENTE em
/// testes. Dados 100% fictícios.
class RepositorioPacienteFalso implements RepositorioPaciente {
  RepositorioPacienteFalso([List<Paciente> iniciais = const []])
    : pacientes = [...iniciais];

  final List<Paciente> pacientes;
  final chamadas = <String>[];

  /// Ids com agendamentos (excluir deve falhar, como a FK do banco).
  final comAgendamentos = <String>{};

  /// Quando definido, a próxima operação falha com este erro.
  ErroAplicativo? proximoErro;
  var _seq = 0;

  Resultado<T>? _falhaProgramada<T>() {
    final erro = proximoErro;
    if (erro == null) return null;
    proximoErro = null;
    return Resultado.erro(erro);
  }

  int _indice(String id) => pacientes.indexWhere((p) => p.id == id);

  static const _naoEncontrado = ErroAplicativo(
    TipoErro.naoEncontrado,
    'Registro não encontrado.',
  );

  @override
  Future<Resultado<List<Paciente>>> listar() async {
    chamadas.add('listar');
    final ordenados = [...pacientes]..sort((a, b) => a.nome.compareTo(b.nome));
    return _falhaProgramada() ?? Resultado.ok(ordenados);
  }

  @override
  Future<Resultado<Paciente>> buscar(String id) async {
    chamadas.add('buscar:$id');
    final i = _indice(id);
    return _falhaProgramada() ??
        (i < 0
            ? const Resultado.erro(_naoEncontrado)
            : Resultado.ok(pacientes[i]));
  }

  @override
  Future<Resultado<Paciente>> criar(DadosPaciente dados) async {
    chamadas.add('criar:${dados.nome}:${dados.telefone}:${dados.email}');
    final falha = _falhaProgramada<Paciente>();
    if (falha != null) return falha;
    final p = Paciente(
      id: 'novo-${++_seq}',
      nome: dados.nome,
      telefone: dados.telefone,
      email: dados.email,
    );
    pacientes.add(p);
    return Resultado.ok(p);
  }

  @override
  Future<Resultado<Paciente>> atualizar(String id, DadosPaciente dados) async {
    chamadas.add('atualizar:$id:${dados.nome}:${dados.telefone}');
    final falha = _falhaProgramada<Paciente>();
    if (falha != null) return falha;
    final i = _indice(id);
    if (i < 0) return const Resultado.erro(_naoEncontrado);
    final p = Paciente(
      id: id,
      nome: dados.nome,
      telefone: dados.telefone,
      email: dados.email,
      ativo: pacientes[i].ativo,
    );
    pacientes[i] = p;
    return Resultado.ok(p);
  }

  @override
  Future<Resultado<Paciente>> definirAtivo(
    String id, {
    required bool ativo,
  }) async {
    chamadas.add('ativo:$id:$ativo');
    final falha = _falhaProgramada<Paciente>();
    if (falha != null) return falha;
    final i = _indice(id);
    if (i < 0) return const Resultado.erro(_naoEncontrado);
    pacientes[i] = pacientes[i].copiarCom(ativo: ativo);
    return Resultado.ok(pacientes[i]);
  }

  @override
  Future<Resultado<void>> excluir(String id) async {
    chamadas.add('excluir:$id');
    final falha = _falhaProgramada<void>();
    if (falha != null) return falha;
    if (comAgendamentos.contains(id)) {
      return const Resultado.erro(
        ErroAplicativo(TipoErro.emUso, 'Este paciente possui agendamentos.'),
      );
    }
    final i = _indice(id);
    if (i < 0) return const Resultado.erro(_naoEncontrado);
    pacientes.removeAt(i);
    return const Resultado.ok(null);
  }
}
