@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guarda de arquitetura: o mesmo código deve compilar para Web e Android.
///
/// Bibliotecas exclusivas de uma plataforma só podem aparecer em arquivos
/// listados em [_permitidos], que isolam a diferença atrás de uma interface.
/// Ao precisar de uma, crie o ponto isolado e registre-o aqui com o motivo.
void main() {
  // Exclusivas do navegador (quebram o build Android) ou de plataformas
  // nativas (quebram o build web).
  const proibidas = {
    'dart:html': 'só existe na web',
    'dart:js': 'só existe na web',
    'dart:js_interop': 'só existe na web',
    'dart:js_util': 'só existe na web',
    'package:web/': 'só existe na web',
    'dart:io': 'não existe na web',
    'dart:ffi': 'não existe na web',
    // Regra do projeto: o Material vem do pacote material_ui.
    'package:flutter/material.dart': 'Material antigo (use material_ui)',
  };

  // Arquivo → bibliotecas que ele pode importar, com a justificativa.
  const permitidos = <String, Set<String>>{
    // Adaptador para pacotes que ainda usam o Material antigo
    // (table_calendar).
    'lib/apresentacao/comum/componentes/material_legado.dart': {
      'package:flutter/material.dart',
    },
  };

  final importacao = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');

  test('lib/ não importa bibliotecas exclusivas de uma plataforma', () {
    final arquivos = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(arquivos, isNotEmpty, reason: 'rode a partir da raiz do projeto');

    final violacoes = <String>[];
    for (final arquivo in arquivos) {
      final caminho = arquivo.path.replaceAll(r'\', '/');
      final liberadas = permitidos[caminho] ?? const <String>{};
      for (final linha in arquivo.readAsLinesSync()) {
        final uri = importacao.firstMatch(linha)?.group(1);
        if (uri == null) continue;
        for (final MapEntry(key: proibida, value: motivo)
            in proibidas.entries) {
          if (uri.startsWith(proibida) && !liberadas.contains(proibida)) {
            violacoes.add('$caminho importa $uri ($motivo)');
          }
        }
      }
    }
    expect(violacoes, isEmpty);
  });

  test('a lista de exceções não tem arquivos que já não existem', () {
    for (final caminho in permitidos.keys) {
      expect(File(caminho).existsSync(), isTrue, reason: caminho);
    }
  });
}
