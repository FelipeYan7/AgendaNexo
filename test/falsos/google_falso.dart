import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_sincronizacao.dart';
import 'package:agenda_nexo/dados/servicos/servico_autorizacao_google.dart';
import 'package:agenda_nexo/dados/servicos/servico_calendario_google.dart';

/// Calendário Google em memória, usado SOMENTE em testes. Guarda os eventos
/// por ID e permite programar falhas.
class CalendarioGoogleFalso implements CalendarioGoogle {
  final calendarios = <String>{};
  final eventos = <String, EventoAtendimento>{};
  final chamadas = <String>[];

  /// Falhas programadas por ID de evento (consumidas na primeira chamada).
  final falhas = <String, FalhaGoogle>{};
  var _seq = 0;

  FalhaGoogle? _falha(String id) => falhas.remove(id);

  @override
  Future<String> criarCalendario() async {
    final id = 'cal${++_seq}@group.calendar.google.com';
    calendarios.add(id);
    chamadas.add('criarCalendario');
    return id;
  }

  @override
  Future<bool> calendarioExiste(String calendarioId) async =>
      calendarios.contains(calendarioId);

  @override
  Future<void> salvarEvento(
    String calendarioId,
    EventoAtendimento evento, {
    required bool novo,
  }) async {
    chamadas.add('salvar:${evento.id}');
    final f = _falha(evento.id);
    if (f != null) throw f;
    eventos[evento.id] = evento;
  }

  @override
  Future<void> excluirEvento(String calendarioId, String eventoId) async {
    chamadas.add('excluir:$eventoId');
    final f = _falha(eventoId);
    if (f != null) throw f;
    eventos.remove(eventoId);
  }

  @override
  void fechar() {}
}

/// Autorização Google simulada: [autorizado] indica se já há token sem
/// precisar de interação; [concedeAoPedir] simula o usuário aceitando o
/// popup de consentimento.
class AutorizacaoGoogleFalsa implements AutorizacaoGoogle {
  AutorizacaoGoogleFalsa(this.calendario);

  final CalendarioGoogleFalso calendario;
  bool autorizado = false;
  bool concedeAoPedir = true;
  int pedidosInterativos = 0;
  int tokensDescartados = 0;

  @override
  bool disponivel = true;

  @override
  Future<void> inicializar() async {}

  @override
  Future<CalendarioGoogle?> obterCalendario({required bool interativo}) async {
    if (!autorizado && interativo) {
      pedidosInterativos++;
      autorizado = concedeAoPedir;
    }
    return autorizado ? calendario : null;
  }

  @override
  Future<void> descartarToken() async {
    tokensDescartados++;
    autorizado = false;
  }

  @override
  Future<void> sair() async => autorizado = false;
}

/// [RepositorioSincronizacao] estático para testes de tela.
class RepositorioSincronizacaoFalso extends RepositorioSincronizacao {
  RepositorioSincronizacaoFalso({
    this.situacao = SituacaoGoogle.desconectado,
    this.pendentes = 0,
  });

  @override
  SituacaoGoogle situacao;
  @override
  int pendentes;
  @override
  bool sincronizando = false;
  @override
  bool precisaAutorizar = false;
  @override
  int comErro = 0;
  @override
  ErroAplicativo? ultimoErro;
  @override
  DateTime? ultimaSincronizacao;
  @override
  int rodadas = 0;

  final chamadas = <String>[];

  @override
  Future<void> carregarEstado() async {
    chamadas.add('carregarEstado');
    // Como o repositório real quando o Google está indisponível: notifica
    // sem esperar nada antes.
    notifyListeners();
  }

  @override
  Future<Resultado<void>> conectar() async {
    chamadas.add('conectar');
    situacao = SituacaoGoogle.conectado;
    notifyListeners();
    return const Resultado.ok(null);
  }

  @override
  Future<Resultado<void>> desconectar() async {
    chamadas.add('desconectar');
    situacao = SituacaoGoogle.desconectado;
    notifyListeners();
    return const Resultado.ok(null);
  }

  @override
  Future<Resultado<void>> sincronizar({bool interativo = false}) async {
    chamadas.add('sincronizar:$interativo');
    return const Resultado.ok(null);
  }

  @override
  Future<void> encerrarSessao() async => chamadas.add('encerrarSessao');
}
