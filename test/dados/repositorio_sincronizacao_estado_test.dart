import 'package:agenda_nexo/dados/repositorios/repositorio_sincronizacao.dart';
import 'package:agenda_nexo/dados/servicos/servico_fila_sincronizacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../falsos/google_falso.dart';

/// Situação inicial do Google Agenda, antes de qualquer consulta ao banco.
void main() {
  // Cliente sem uso real: estes testes não fazem chamadas.
  final cliente = SupabaseClient('http://127.0.0.1:1', 'sb_publishable_teste');

  test('sem Client ID, começa indisponível (sem depender da Home)', () {
    final repositorio = RepositorioSincronizacaoSupabase(
      ServicoFilaSincronizacao(cliente),
      AutorizacaoGoogleFalsa(CalendarioGoogleFalso())..disponivel = false,
    );
    expect(repositorio.situacao, SituacaoGoogle.indisponivel);
  });

  test('com Client ID, começa desconectado até carregar o estado', () {
    final repositorio = RepositorioSincronizacaoSupabase(
      ServicoFilaSincronizacao(cliente),
      AutorizacaoGoogleFalsa(CalendarioGoogleFalso()),
    );
    expect(repositorio.situacao, SituacaoGoogle.desconectado);
  });
}
