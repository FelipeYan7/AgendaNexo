import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../configuracao/ambiente.dart';
import '../dados/repositorios/repositorio_agendamento.dart';
import '../dados/repositorios/repositorio_autenticacao.dart';
import '../dados/repositorios/repositorio_bloqueios.dart';
import '../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../dados/repositorios/repositorio_feriados.dart';
import '../dados/repositorios/repositorio_indicadores.dart';
import '../dados/repositorios/repositorio_paciente.dart';
import '../dados/repositorios/repositorio_sincronizacao.dart';
import '../dados/servicos/armazenamento_seguro.dart';
import '../dados/servicos/servico_autorizacao_google.dart';
import '../dados/servicos/servico_fila_sincronizacao.dart';
import '../dados/servicos/servico_servidor_teste.dart';
import '../apresentacao/servidor_teste/controladores/controlador_servidor_teste.dart';
import 'aplicativo.dart';
import 'aplicativo_servidor_teste.dart';

/// Ponto único de montagem das dependências reais (Supabase e Google).
/// Os testes montam o [AplicativoAgendaNexo] com implementações falsas.
///
/// Para uma nova funcionalidade: crie o repositório em `dados/`, instancie-o
/// aqui e exponha-o em [AplicativoAgendaNexo] via `provider`.
///
/// Na versão de TESTE (`SERVIDOR_CONFIGURAVEL=true`), o endereço do Supabase
/// local vem do aparelho: sem endereço salvo, abre a tela para informá-lo.
Future<Widget> montarAplicativo() async {
  await initializeDateFormatting('pt_BR');
  if (!Ambiente.servidorConfiguravel) return _montar();

  final servico = ServicoServidorTeste();
  final url = await servico.ler();
  if (url == null) {
    return AplicativoServidorTeste(
      controlador: ControladorServidorTeste(
        testar: (u) => servico.responde(u, Ambiente.chavePublicaSupabase),
        salvar: servico.salvar,
      ),
      aoConcluir: (_) async => runApp(await montarAplicativo()),
    );
  }
  return _montar(
    url: url,
    servidorTeste: ServidorTesteAtivo(
      endereco: url,
      trocar: () async {
        await servico.esquecer();
        await Supabase.instance.dispose();
        runApp(await montarAplicativo());
      },
    ),
  );
}

Future<AplicativoAgendaNexo> _montar({
  String? url,
  ServidorTesteAtivo? servidorTeste,
}) async {
  Ambiente.validar(url: url);

  await Supabase.initialize(
    url: url ?? Ambiente.urlSupabase,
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
    repositorioConfiguracaoAgenda: RepositorioConfiguracaoAgendaSupabase(
      cliente,
    ),
    repositorioFeriados: RepositorioFeriadosSupabase(cliente),
    repositorioBloqueios: RepositorioBloqueiosSupabase(cliente),
    repositorioIndicadores: RepositorioIndicadoresSupabase(cliente),
    repositorioSincronizacao: RepositorioSincronizacaoSupabase(
      ServicoFilaSincronizacao(cliente),
      google,
    ),
    servidorTeste: servidorTeste,
  );
}
