import 'dart:async';

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/apresentacao/autenticacao/controladores/controladores_autenticacao.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_autenticacao_falso.dart';

void main() {
  test('ControladorLogin expõe carregamento e ignora toque duplo', () async {
    final autenticacao = RepositorioAutenticacaoFalso()
      ..travaEntrar = Completer<void>();
    final controlador = ControladorLogin(autenticacao);

    final primeira = controlador.entrar('a@exemplo.test', 'senha123');
    expect(controlador.carregando, isTrue);

    final segunda = await controlador.entrar('a@exemplo.test', 'senha123');
    expect(
      segunda,
      isNull,
      reason: 'segunda chamada durante o carregamento é ignorada',
    );

    autenticacao.travaEntrar!.complete();
    expect(await primeira, isA<Sucesso<void>>());
    expect(controlador.carregando, isFalse);
    expect(
      autenticacao.chamadas.where((c) => c.startsWith('entrar')).length,
      1,
    );
  });

  test('ControladorLogin guarda o erro e limpa na próxima tentativa', () async {
    final autenticacao = RepositorioAutenticacaoFalso()
      ..resultadoEntrar = const Resultado.erro(
        ErroAplicativo(
          TipoErro.credenciaisInvalidas,
          'E-mail ou senha incorretos.',
        ),
      );
    final controlador = ControladorLogin(autenticacao);

    await controlador.entrar('a@exemplo.test', 'errada1');
    expect(controlador.erro?.tipo, TipoErro.credenciaisInvalidas);

    autenticacao.resultadoEntrar = const Resultado.ok(null);
    await controlador.entrar('a@exemplo.test', 'certa123');
    expect(controlador.erro, isNull);
  });

  test('ControladorRecuperacaoSenha avança para a etapa do código', () async {
    final controlador = ControladorRecuperacaoSenha(
      RepositorioAutenticacaoFalso(),
    );
    expect(controlador.etapa, EtapaRecuperacao.informarEmail);
    await controlador.solicitarCodigo('a@exemplo.test');
    expect(controlador.etapa, EtapaRecuperacao.informarCodigo);
    controlador.voltarParaEmail();
    expect(controlador.etapa, EtapaRecuperacao.informarEmail);
  });

  test(
    'ControladorConfirmacaoEmail bloqueia reenvio durante a espera',
    () async {
      final autenticacao = RepositorioAutenticacaoFalso();
      final controlador = ControladorConfirmacaoEmail(
        autenticacao,
        esperaReenvio: 60,
      );

      await controlador.reenviar('a@exemplo.test');
      expect(controlador.segundosParaReenvio, 60);
      expect(controlador.podeReenviar, isFalse);
      expect(await controlador.reenviar('a@exemplo.test'), isNull);
      expect(
        autenticacao.chamadas.where((c) => c.startsWith('reenviar')).length,
        1,
      );
      controlador.dispose();
    },
  );
}
