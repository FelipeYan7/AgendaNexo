import 'dart:async';

import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:http/http.dart' as http;

/// Categorias de falha da Google Calendar API relevantes para a
/// sincronização.
enum TipoFalhaGoogle {
  /// Token inválido ou revogado (401): é preciso autorizar de novo.
  semAutorizacao,

  /// Cota ou limite de requisições (403 rateLimit/429): tentar mais tarde.
  limite,

  /// Erro temporário do Google (5xx) ou de rede: tentar mais tarde.
  temporaria,

  /// Recurso inexistente (404/410).
  naoEncontrado,

  /// O ID já existe (409), ex.: evento criado num envio anterior.
  conflito,

  /// Qualquer outra recusa (ex.: 400, 403 sem permissão).
  outra,
}

/// Falha da Calendar API já classificada. A [descricao] é curta e técnica
/// (ex.: "HTTP 429"); nunca contém dados de pacientes.
class FalhaGoogle implements Exception {
  const FalhaGoogle(this.tipo, this.descricao);

  final TipoFalhaGoogle tipo;
  final String descricao;

  /// Vale a pena tentar de novo mais tarde, com espera crescente.
  bool get transitoria =>
      tipo == TipoFalhaGoogle.limite || tipo == TipoFalhaGoogle.temporaria;

  @override
  String toString() => 'FalhaGoogle($tipo, $descricao)';
}

/// Dados mínimos de um atendimento enviados ao Google: só horário e um
/// título genérico. Sem nome, telefone, e-mail, convidados ou descrição.
class EventoAtendimento {
  const EventoAtendimento({
    required this.id,
    required this.inicio,
    required this.fim,
  });

  /// ID definido pelo app (UUID do agendamento sem hífens): torna a criação
  /// idempotente.
  final String id;
  final DateTime inicio;
  final DateTime fim;

  static const titulo = 'Atendimento';
  static const fuso = 'America/Sao_Paulo';
}

/// Operações no calendário secundário "Atendimentos", criado pelo próprio
/// app (escopo `calendar.app.created`: o app não enxerga a agenda pessoal).
abstract class CalendarioGoogle {
  Future<String> criarCalendario();

  Future<bool> calendarioExiste(String calendarioId);

  /// Cria ou atualiza o evento. [novo] indica que provavelmente ainda não
  /// existe (tenta inserir primeiro); em conflito ou ausência, troca de
  /// estratégia, então a operação é idempotente.
  Future<void> salvarEvento(
    String calendarioId,
    EventoAtendimento evento, {
    required bool novo,
  });

  /// Remove o evento. Se ele já não existir (404/410), considera sucesso.
  Future<void> excluirEvento(String calendarioId, String eventoId);

  /// Libera a conexão HTTP.
  void fechar();
}

class ServicoCalendarioGoogle implements CalendarioGoogle {
  ServicoCalendarioGoogle(this._http) : _api = gcal.CalendarApi(_http);

  static const escopos = [gcal.CalendarApi.calendarAppCreatedScope];
  static const nomeCalendario = 'Atendimentos';

  final http.Client _http;
  final gcal.CalendarApi _api;

  Future<T> _chamar<T>(Future<T> Function() chamada) async {
    try {
      return await chamada();
    } on gcal.DetailedApiRequestError catch (e) {
      throw _classificar(e);
    } on http.ClientException {
      throw const FalhaGoogle(TipoFalhaGoogle.temporaria, 'Falha de rede');
    } on TimeoutException {
      throw const FalhaGoogle(TipoFalhaGoogle.temporaria, 'Tempo esgotado');
    }
  }

  static FalhaGoogle _classificar(gcal.DetailedApiRequestError e) {
    final status = e.status ?? 0;
    final motivos = e.errors.map((x) => x.reason).whereType<String>();
    final descricao = 'HTTP $status';
    if (status == 401) {
      return FalhaGoogle(TipoFalhaGoogle.semAutorizacao, descricao);
    }
    if (status == 429 ||
        (status == 403 &&
            motivos.any((r) => r.toLowerCase().contains('ratelimit')))) {
      return FalhaGoogle(TipoFalhaGoogle.limite, descricao);
    }
    if (status >= 500) {
      return FalhaGoogle(TipoFalhaGoogle.temporaria, descricao);
    }
    if (status == 404 || status == 410) {
      return FalhaGoogle(TipoFalhaGoogle.naoEncontrado, descricao);
    }
    if (status == 409) return FalhaGoogle(TipoFalhaGoogle.conflito, descricao);
    return FalhaGoogle(TipoFalhaGoogle.outra, descricao);
  }

  @override
  Future<String> criarCalendario() => _chamar(() async {
    final criado = await _api.calendars.insert(
      gcal.Calendar(
        summary: nomeCalendario,
        description: 'Horários de atendimento criados pelo AgendaNexo.',
        timeZone: EventoAtendimento.fuso,
      ),
    );
    return criado.id!;
  });

  @override
  Future<bool> calendarioExiste(String calendarioId) async {
    try {
      await _chamar(() => _api.calendars.get(calendarioId));
      return true;
    } on FalhaGoogle catch (f) {
      if (f.tipo == TipoFalhaGoogle.naoEncontrado) return false;
      rethrow;
    }
  }

  gcal.Event _evento(EventoAtendimento e) => gcal.Event(
    id: e.id,
    summary: EventoAtendimento.titulo,
    status: 'confirmed',
    start: gcal.EventDateTime(
      dateTime: e.inicio.toUtc(),
      timeZone: EventoAtendimento.fuso,
    ),
    end: gcal.EventDateTime(
      dateTime: e.fim.toUtc(),
      timeZone: EventoAtendimento.fuso,
    ),
  );

  Future<void> _inserir(String cal, EventoAtendimento e) =>
      _chamar(() => _api.events.insert(_evento(e), cal));

  Future<void> _atualizar(String cal, EventoAtendimento e) =>
      _chamar(() => _api.events.update(_evento(e), cal, e.id));

  @override
  Future<void> salvarEvento(
    String calendarioId,
    EventoAtendimento evento, {
    required bool novo,
  }) async {
    if (novo) {
      try {
        await _inserir(calendarioId, evento);
      } on FalhaGoogle catch (f) {
        // 409: o ID já existe (envio anterior sem confirmação, ou evento
        // excluído antes): atualizar restaura e corrige o evento.
        if (f.tipo != TipoFalhaGoogle.conflito) rethrow;
        await _atualizar(calendarioId, evento);
      }
      return;
    }
    try {
      await _atualizar(calendarioId, evento);
    } on FalhaGoogle catch (f) {
      if (f.tipo != TipoFalhaGoogle.naoEncontrado) rethrow;
      await _inserir(calendarioId, evento);
    }
  }

  @override
  Future<void> excluirEvento(String calendarioId, String eventoId) async {
    try {
      await _chamar(() => _api.events.delete(calendarioId, eventoId));
    } on FalhaGoogle catch (f) {
      if (f.tipo != TipoFalhaGoogle.naoEncontrado) rethrow;
    }
  }

  @override
  void fechar() => _http.close();
}
