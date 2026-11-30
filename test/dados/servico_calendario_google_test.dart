import 'dart:convert';

import 'package:agenda_nexo/dados/servicos/servico_calendario_google.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Testa o [ServicoCalendarioGoogle] com respostas HTTP simuladas no formato
/// da Calendar API v3 (sem rede, sem conta Google).
void main() {
  late List<http.Request> requisicoes;

  ServicoCalendarioGoogle servico(
    http.Response Function(http.Request r) responder,
  ) {
    requisicoes = [];
    return ServicoCalendarioGoogle(
      MockClient((r) async {
        requisicoes.add(r);
        return responder(r);
      }),
    );
  }

  http.Response erro(int status, [String motivo = 'x']) => http.Response(
    jsonEncode({
      'error': {
        'code': status,
        'message': 'erro',
        'errors': [
          {'reason': motivo, 'message': 'erro'},
        ],
      },
    }),
    status,
    headers: {'content-type': 'application/json'},
  );

  http.Response ok([Map<String, dynamic> corpo = const {}]) => http.Response(
    jsonEncode(corpo),
    200,
    headers: {'content-type': 'application/json'},
  );

  final evento = EventoAtendimento(
    id: '1111222233334444555566667777aaaa',
    inicio: DateTime.utc(2026, 12, 1, 17),
    fim: DateTime.utc(2026, 12, 1, 17, 50),
  );
  const cal = 'cal1@group.calendar.google.com';

  test('evento leva só título genérico e horário (minimização)', () async {
    final s = servico((_) => ok({'id': evento.id}));
    await s.salvarEvento(cal, evento, novo: true);

    final r = requisicoes.single;
    expect(r.method, 'POST');
    expect(
      r.url.path,
      contains('/calendars/${Uri.encodeComponent(cal)}/events'),
    );
    final corpo = jsonDecode(r.body) as Map<String, dynamic>;
    expect(corpo.keys.toSet(), {'id', 'summary', 'status', 'start', 'end'});
    expect(corpo['summary'], 'Atendimento');
    expect(corpo['id'], evento.id);
    expect(corpo['start']['timeZone'], 'America/Sao_Paulo');
    expect(corpo['start']['dateTime'], '2026-12-01T17:00:00.000Z');
  });

  test('409 ao inserir (já existe): atualiza no mesmo ID', () async {
    final s = servico(
      (r) =>
          r.method == 'POST' ? erro(409, 'duplicate') : ok({'id': evento.id}),
    );
    await s.salvarEvento(cal, evento, novo: true);
    expect(requisicoes.map((r) => r.method), ['POST', 'PUT']);
    expect(requisicoes.last.url.path, endsWith('/events/${evento.id}'));
  });

  test('404 ao atualizar (não existe): insere', () async {
    final s = servico(
      (r) => r.method == 'PUT' ? erro(404, 'notFound') : ok({'id': evento.id}),
    );
    await s.salvarEvento(cal, evento, novo: false);
    expect(requisicoes.map((r) => r.method), ['PUT', 'POST']);
  });

  test('excluir evento inexistente (404/410) é sucesso', () async {
    for (final status in [404, 410]) {
      final s = servico((_) => erro(status, 'deleted'));
      await s.excluirEvento(cal, evento.id);
      expect(requisicoes.single.method, 'DELETE');
    }
  });

  test('classifica falhas para decidir nova tentativa', () async {
    Future<FalhaGoogle> falha(http.Response resposta) async {
      final s = servico((_) => resposta);
      try {
        await s.salvarEvento(cal, evento, novo: false);
      } on FalhaGoogle catch (f) {
        return f;
      }
      fail('esperava FalhaGoogle');
    }

    expect((await falha(erro(401))).tipo, TipoFalhaGoogle.semAutorizacao);
    expect((await falha(erro(429))).tipo, TipoFalhaGoogle.limite);
    expect(
      (await falha(erro(403, 'rateLimitExceeded'))).tipo,
      TipoFalhaGoogle.limite,
    );
    expect((await falha(erro(403, 'forbidden'))).tipo, TipoFalhaGoogle.outra);
    final servidor = await falha(erro(503));
    expect(servidor.tipo, TipoFalhaGoogle.temporaria);
    expect(servidor.transitoria, isTrue);
    expect(servidor.descricao, 'HTTP 503');
  });

  test('calendário apagado pelo usuário é detectado', () async {
    expect(
      await servico((_) => erro(404, 'notFound')).calendarioExiste(cal),
      isFalse,
    );
    expect(await servico((_) => ok({'id': cal})).calendarioExiste(cal), isTrue);
  });

  test('cria o calendário "Atendimentos" no fuso de São Paulo', () async {
    final s = servico((_) => ok({'id': cal}));
    expect(await s.criarCalendario(), cal);
    final corpo = jsonDecode(requisicoes.single.body) as Map<String, dynamic>;
    expect(corpo['summary'], 'Atendimentos');
    expect(corpo['timeZone'], 'America/Sao_Paulo');
  });
}
