import 'package:agenda_nexo/apresentacao/servidor_teste/controladores/controlador_servidor_teste.dart';
import 'package:agenda_nexo/apresentacao/servidor_teste/tela_servidor_teste.dart';
import 'package:agenda_nexo/dados/servicos/servico_servidor_teste.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

/// Versão de teste: tela e regras do servidor informado no aparelho.
void main() {
  group('ControladorServidorTeste', () {
    late List<String> testados;
    late List<String> salvos;
    late bool responde;
    late ControladorServidorTeste controlador;

    setUp(() {
      testados = [];
      salvos = [];
      responde = true;
      controlador = ControladorServidorTeste(
        testar: (url) async {
          testados.add(url);
          return responde;
        },
        salvar: (url) async => salvos.add(url),
      );
    });

    test('endereço válido que responde é salvo', () async {
      controlador.alterar('192.168.0.15');
      expect(await controlador.confirmar(), 'http://192.168.0.15:54321');
      expect(salvos, ['http://192.168.0.15:54321']);
      expect(controlador.erro, isNull);
    });

    test('endereço inválido nem chega a ser testado', () async {
      controlador.alterar('exemplo.com');
      expect(await controlador.confirmar(), isNull);
      expect(controlador.erro?.tipo, TipoErro.dadosInvalidos);
      expect(testados, isEmpty);
    });

    test('sem resposta: explica o que conferir e não salva', () async {
      responde = false;
      controlador.alterar('192.168.0.15');
      expect(await controlador.confirmar(), isNull);
      expect(controlador.erro?.tipo, TipoErro.semConexao);
      expect(controlador.erro?.mensagem, contains('mesma rede Wi-Fi'));
      expect(salvos, isEmpty);

      // Corrigir o campo apaga o erro.
      controlador.alterar('192.168.0.16');
      expect(controlador.erro, isNull);
    });
  });

  test('ServicoServidorTeste consulta a rota de saúde do Auth', () async {
    final pedidos = <http.Request>[];
    final servico = ServicoServidorTeste(
      cliente: MockClient((pedido) async {
        pedidos.add(pedido);
        final ok = pedido.url.host == '192.168.0.15';
        return http.Response('{}', ok ? 200 : 503);
      }),
    );
    expect(
      await servico.responde('http://192.168.0.15:54321', 'sb_publishable_x'),
      isTrue,
    );
    expect(pedidos.single.url.path, '/auth/v1/health');
    expect(pedidos.single.headers['apikey'], 'sb_publishable_x');
    expect(
      await servico.responde('http://192.168.0.16:54321', 'sb_publishable_x'),
      isFalse,
    );
  });

  testWidgets('tela pede o endereço e conclui ao conectar', (tester) async {
    String? concluido;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaServidorTeste(
          controlador: ControladorServidorTeste(
            testar: (_) async => true,
            salvar: (_) async {},
          ),
          aoConcluir: (url) => concluido = url,
        ),
      ),
    );
    expect(find.text('Servidor de teste'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '192.168.0.15');
    await tester.tap(find.text('Conectar'));
    await tester.pumpAndSettle();
    expect(concluido, 'http://192.168.0.15:54321');
  });
}
