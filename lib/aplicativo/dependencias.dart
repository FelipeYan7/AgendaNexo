import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../configuracao/ambiente.dart';
import '../dados/repositorios/repositorio_agendamento.dart';
import '../dados/repositorios/repositorio_autenticacao.dart';
import '../dados/repositorios/repositorio_paciente.dart';
import '../dados/repositorios/repositorio_sincronizacao.dart';
import '../dados/servicos/armazenamento_seguro.dart';
import '../dados/servicos/servico_autorizacao_google.dart';
import '../dados/servicos/servico_fila_sincronizacao.dart';
import 'aplicativo.dart';

/// Ponto único de montagem das dependências reais (Supabase e Google).
/// Os testes montam o [AplicativoAgendaNexo] com implementações falsas.
///
/// Para uma nova funcionalidade: crie o repositório em `dados/`, instancie-o
/// aqui e exponha-o em [AplicativoAgendaNexo] via `provider`.
Future<AplicativoAgendaNexo> montarAplicativo() async {
  Ambiente.validar();
  await initializeDateFormatting('pt_BR');

  await Supabase.initialize(
    url: Ambiente.urlSupabase,
    publishableKey: Ambiente.chavePublicaSupabase,
    authOptions: const FlutterAuthClientOptions(
      localStorage: ArmazenamentoSessaoSeguro(),
      pkceAsyncStorage: ArmazenamentoPkceSeguro(),
    ),
  );

  // Inicializa o Google Sign-In já na abertura: na web, a autorização
  // precisa ocorrer logo após o clique, sem esperas antes do popup. Uma
  // falha aqui não impede o uso do app; só deixa a integração indisponível.
  final google = AutorizacaoGoogleSignIn(Ambiente.idClienteWebGoogle);
  try {
    await google.inicializar();
  } catch (e) {
    // Só o tipo do erro: a mensagem pode conter dados da configuração.
    debugPrint('Google Sign-In indisponível: ${e.runtimeType}');
  }

  final cliente = Supabase.instance.client;
  return AplicativoAgendaNexo(
    repositorioAutenticacao: RepositorioAutenticacaoSupabase(cliente.auth),
    repositorioPaciente: RepositorioPacienteSupabase(cliente),
    repositorioAgendamento: RepositorioAgendamentoSupabase(cliente),
    repositorioSincronizacao: RepositorioSincronizacaoSupabase(
      ServicoFilaSincronizacao(cliente),
      google,
    ),
  );
}
