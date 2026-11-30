import 'package:agenda_nexo/dominio/modelos/agendamento.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regras dos modelos de domínio (dados fictícios).
void main() {
  group('Paciente.correspondeABusca', () {
    const joao = Paciente(
      id: 'p1',
      nome: 'João Conceição',
      telefone: '11988887777',
      email: 'joao@exemplo.test',
    );

    test('busca vazia corresponde a todos', () {
      expect(joao.correspondeABusca(''), isTrue);
      expect(joao.correspondeABusca('   '), isTrue);
    });

    test('nome sem diferenciar acentos e maiúsculas', () {
      expect(joao.correspondeABusca('JOAO conceicao'), isTrue);
      expect(joao.correspondeABusca('maria'), isFalse);
    });

    test('e-mail', () {
      expect(joao.correspondeABusca('exemplo.test'), isTrue);
    });

    test('telefone com ou sem máscara, a partir de 3 dígitos', () {
      expect(joao.correspondeABusca('(11) 98888'), isTrue);
      expect(joao.correspondeABusca('7777'), isTrue);
      // Dois dígitos casariam com quase todos os telefones: ignorados.
      expect(joao.correspondeABusca('11'), isFalse);
    });
  });

  group('Agendamento', () {
    test('lê horários do banco (UTC) no fuso do aparelho', () {
      final a = Agendamento.deMapa({
        'id': 'a1',
        'paciente_id': 'p1',
        'inicio': '2026-12-01T17:00:00+00:00',
        'fim': '2026-12-01T17:50:00+00:00',
        'status': 'realizado',
        'sinc_status': 'sincronizado',
        'sinc_versao': 2,
        'paciente': {
          'id': 'p1',
          'nome': 'Ana Exemplo',
          'telefone': '2133334444',
          'email': null,
          'ativo': true,
        },
      });
      expect(a.inicio.isUtc, isFalse);
      expect(a.inicio.toUtc(), DateTime.utc(2026, 12, 1, 17));
      expect(a.duracao, const Duration(minutes: 50));
      expect(a.status, StatusAgendamento.realizado);
      expect(a.sincStatus, StatusSincronizacao.sincronizado);
      expect(a.paciente?.nome, 'Ana Exemplo');
    });

    test('envia horários ao banco sempre em UTC', () {
      final inicio = DateTime(2026, 12, 1, 14);
      final mapa = DadosAgendamento(
        pacienteId: 'p1',
        inicio: inicio,
        fim: inicio.add(const Duration(minutes: 50)),
      ).paraMapa();
      expect(mapa['inicio'], inicio.toUtc().toIso8601String());
      expect((mapa['inicio'] as String).endsWith('Z'), isTrue);
      expect(mapa['status'], 'agendado');
    });

    test('possuiEventoGoogle decide a exclusão em duas etapas', () {
      Agendamento com({
        int sincVersao = 0,
        StatusSincronizacao s = StatusSincronizacao.desativada,
      }) => Agendamento(
        id: 'a',
        pacienteId: 'p',
        inicio: DateTime(2026, 12, 1, 9),
        fim: DateTime(2026, 12, 1, 10),
        sincStatus: s,
        sincVersao: sincVersao,
      );
      // Nunca enviado e integração desligada: pode apagar direto.
      expect(com().possuiEventoGoogle, isFalse);
      // Já enviado, ou aguardando envio: o Google precisa ser avisado.
      expect(com(sincVersao: 1).possuiEventoGoogle, isTrue);
      expect(com(s: StatusSincronizacao.pendente).possuiEventoGoogle, isTrue);
    });
  });
}
