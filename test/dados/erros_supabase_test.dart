import 'dart:async';

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/servicos/erros_supabase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TipoErro tipoDe(Object erro) => traduzirErro(erro).tipo;

  test('códigos do Supabase Auth viram erros tratáveis', () {
    expect(
      tipoDe(const AuthException('x', code: 'invalid_credentials')),
      TipoErro.credenciaisInvalidas,
    );
    expect(
      tipoDe(const AuthException('x', code: 'email_not_confirmed')),
      TipoErro.emailNaoConfirmado,
    );
    expect(
      tipoDe(const AuthException('x', code: 'otp_expired')),
      TipoErro.codigoInvalido,
    );
    expect(
      tipoDe(const AuthException('x', code: 'weak_password')),
      TipoErro.senhaFraca,
    );
    expect(
      tipoDe(const AuthException('x', code: 'over_email_send_rate_limit')),
      TipoErro.limiteExcedido,
    );
  });

  test('falhas de rede viram "sem conexão"', () {
    // O pacote http entrega falhas de socket como ClientException.
    expect(tipoDe(http.ClientException('falhou')), TipoErro.semConexao);
    expect(tipoDe(TimeoutException('lento')), TipoErro.semConexao);
  });

  test('códigos do banco (PostgREST) viram erros tratáveis', () {
    TipoErro banco(String codigo) =>
        tipoDe(PostgrestException(message: 'x', code: codigo));
    expect(banco('23514'), TipoErro.dadosInvalidos);
    expect(banco('23503'), TipoErro.emUso);
    expect(banco('42501'), TipoErro.semPermissao);
    expect(banco('PGRST116'), TipoErro.naoEncontrado);
    expect(banco('PGRST301'), TipoErro.sessaoExpirada);
  });

  group('executarComTratamento', () {
    test('sucesso devolve o valor', () async {
      final r = await executarComTratamento(() async => 42);
      expect((r as Sucesso<int>).valor, 42);
    });

    test('exceção vira Falha traduzida, sem lançar', () async {
      final r = await executarComTratamento<int>(
        () async => throw http.ClientException('rede'),
      );
      expect((r as Falha).erro.tipo, TipoErro.semConexao);
    });

    test('registro não encontrado usa a mensagem informada', () async {
      const erro = ErroAplicativo(TipoErro.naoEncontrado, 'Sumiu.');
      final r = await executarComTratamento<void>(
        () async => throw const RegistroNaoEncontrado(erro),
      );
      expect((r as Falha).erro.mensagem, 'Sumiu.');
    });

    test('tradução específica tem prioridade e pode recusar', () async {
      const especifico = ErroAplicativo(TipoErro.dadosInvalidos, 'Própria.');
      ErroAplicativo? traduzir(Object e) => e is StateError ? especifico : null;
      final r1 = await executarComTratamento<void>(
        () async => throw StateError('x'),
        traduzirEspecifico: traduzir,
      );
      expect((r1 as Falha).erro.mensagem, 'Própria.');
      final r2 = await executarComTratamento<void>(
        () async => throw http.ClientException('rede'),
        traduzirEspecifico: traduzir,
      );
      expect((r2 as Falha).erro.tipo, TipoErro.semConexao);
    });
  });

  test('erros desconhecidos não expõem a mensagem técnica original', () {
    final erro = traduzirErro(
      const AuthException('detalhe interno sensível', code: 'xyz'),
    );
    expect(erro.tipo, TipoErro.desconhecido);
    expect(erro.mensagem, isNot(contains('sensível')));
    expect(
      traduzirErro(StateError('interno')).mensagem,
      isNot(contains('interno')),
    );
  });
}
