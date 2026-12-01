import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';

/// Implementação em memória de [RepositorioAgendamento], usada SOMENTE em
/// testes. Reproduz as regras do banco: RN02 (sem horário passado em novo
/// agendamento ou reagendamento), RN03 (sem sobreposição entre ativos) e
/// os [bloqueios] (sem criar, mover ou reativar dentro de um bloqueio).
class RepositorioAgendamentoFalso implements RepositorioAgendamento {
  RepositorioAgendamentoFalso({
    List<Agendamento> iniciais = const [],
    this.pacientes = const [],
    DateTime Function()? agora,
    this.bloqueios = const [],
  }) : agendamentos = [...iniciais],
       _agora = agora ?? DateTime.now;

  final List<Agendamento> agendamentos;
  final List<Paciente> pacientes;
  final List<BloqueioAgenda> bloqueios;
  final DateTime Function() _agora;
  final chamadas = <String>[];
  ErroAplicativo? proximoErro;
  var _seq = 0;

  static const _naoEncontrado = ErroAplicativo(
    TipoErro.naoEncontrado,
    'Agendamento não encontrado.',
  );

  Resultado<T>? _falha<T>() {
    final e = proximoErro;
    proximoErro = null;
    return e == null ? null : Resultado.erro(e);
  }

  Paciente? _paciente(String id) =>
      pacientes.where((p) => p.id == id).firstOrNull;

  /// Mesmas regras do banco, com as mesmas mensagens do repositório real.
  ErroAplicativo? _validar(DadosAgendamento d, {Agendamento? atual}) {
    if ((atual == null || atual.inicio != d.inicio) &&
        d.inicio.isBefore(_agora())) {
      return const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Não é possível agendar em data ou horário que já passou.',
      );
    }
    final conflito =
        d.status == StatusAgendamento.agendado &&
        agendamentos.any(
          (a) =>
              a.id != atual?.id &&
              a.status == StatusAgendamento.agendado &&
              a.inicio.isBefore(d.fim) &&
              d.inicio.isBefore(a.fim),
        );
    if (conflito) {
      return const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Já existe um atendimento nesse horário. Escolha outro horário.',
      );
    }
    final ocupa = d.status == StatusAgendamento.agendado;
    final mudou =
        atual == null ||
        atual.inicio != d.inicio ||
        atual.fim != d.fim ||
        atual.status != StatusAgendamento.agendado;
    if (ocupa && mudou && bloqueios.any((b) => b.sobrepoe(d.inicio, d.fim))) {
      return const ErroAplicativo(
        TipoErro.dadosInvalidos,
        'Esse horário está bloqueado na agenda. Escolha outro horário.',
      );
    }
    return null;
  }

  Agendamento _montar(String id, DadosAgendamento d) => Agendamento(
    id: id,
    pacienteId: d.pacienteId,
    paciente: _paciente(d.pacienteId),
    inicio: d.inicio,
    fim: d.fim,
    status: d.status,
  );

  @override
  Future<Resultado<List<Agendamento>>> listarPeriodo(
    DateTime de,
    DateTime ate,
  ) async {
    chamadas.add('listar');
    final falha = _falha<List<Agendamento>>();
    if (falha != null) return falha;
    final lista =
        agendamentos
            .where((a) => !a.inicio.isBefore(de) && a.inicio.isBefore(ate))
            .toList()
          ..sort((a, b) => a.inicio.compareTo(b.inicio));
    return Resultado.ok(lista);
  }

  @override
  Future<Resultado<Agendamento>> buscar(String id) async {
    chamadas.add('buscar:$id');
    final a = agendamentos.where((a) => a.id == id).firstOrNull;
    return _falha() ??
        (a == null ? const Resultado.erro(_naoEncontrado) : Resultado.ok(a));
  }

  @override
  Future<Resultado<Agendamento>> criar(DadosAgendamento dados) async {
    chamadas.add('criar:${dados.pacienteId}');
    final falha = _falha<Agendamento>();
    if (falha != null) return falha;
    final erro = _validar(dados);
    if (erro != null) return Resultado.erro(erro);
    final a = _montar('a${++_seq}', dados);
    agendamentos.add(a);
    return Resultado.ok(a);
  }

  @override
  Future<Resultado<Agendamento>> atualizar(
    String id,
    DadosAgendamento dados,
  ) async {
    chamadas.add('atualizar:$id:${dados.status.name}');
    final falha = _falha<Agendamento>();
    if (falha != null) return falha;
    final i = agendamentos.indexWhere((a) => a.id == id);
    if (i < 0) return const Resultado.erro(_naoEncontrado);
    final erro = _validar(dados, atual: agendamentos[i]);
    if (erro != null) return Resultado.erro(erro);
    agendamentos[i] = _montar(id, dados);
    return Resultado.ok(agendamentos[i]);
  }

  @override
  Future<Resultado<void>> excluir(Agendamento agendamento) async {
    chamadas.add('excluir:${agendamento.id}');
    final falha = _falha<void>();
    if (falha != null) return falha;
    final antes = agendamentos.length;
    agendamentos.removeWhere((a) => a.id == agendamento.id);
    return agendamentos.length == antes
        ? const Resultado.erro(_naoEncontrado)
        : const Resultado.ok(null);
  }
}
