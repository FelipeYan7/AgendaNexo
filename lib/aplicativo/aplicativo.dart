import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../nucleo/tema/tema_aplicativo.dart';
import '../dados/repositorios/repositorio_agendamento.dart';
import '../dados/repositorios/repositorio_autenticacao.dart';
import '../dados/repositorios/repositorio_bloqueios.dart';
import '../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../dados/repositorios/repositorio_feriados.dart';
import '../dados/repositorios/repositorio_indicadores.dart';
import '../dados/repositorios/repositorio_paciente.dart';
import '../dados/repositorios/repositorio_sincronizacao.dart';
import '../dados/servicos/servico_servidor_teste.dart';
import 'roteador.dart';

/// Raiz do app. Recebe as dependências prontas (Supabase em produção,
/// implementações falsas nos testes).
class AplicativoAgendaNexo extends StatefulWidget {
  const AplicativoAgendaNexo({
    super.key,
    required this.repositorioAutenticacao,
    required this.repositorioPaciente,
    required this.repositorioAgendamento,
    required this.repositorioSincronizacao,
    required this.repositorioConfiguracaoAgenda,
    required this.repositorioFeriados,
    required this.repositorioBloqueios,
    required this.repositorioIndicadores,
    this.servidorTeste,
  });

  final RepositorioAutenticacao repositorioAutenticacao;
  final RepositorioPaciente repositorioPaciente;
  final RepositorioAgendamento repositorioAgendamento;
  final RepositorioSincronizacao repositorioSincronizacao;
  final RepositorioConfiguracaoAgenda repositorioConfiguracaoAgenda;
  final RepositorioFeriados repositorioFeriados;
  final RepositorioBloqueios repositorioBloqueios;
  final RepositorioIndicadores repositorioIndicadores;

  /// Só na versão de teste (servidor informado no aparelho).
  final ServidorTesteAtivo? servidorTeste;

  @override
  State<AplicativoAgendaNexo> createState() => _AplicativoAgendaNexoState();
}

class _AplicativoAgendaNexoState extends State<AplicativoAgendaNexo> {
  late final GoRouter _roteador = criarRoteador(widget.repositorioAutenticacao);

  @override
  void dispose() {
    _roteador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RepositorioAutenticacao>.value(
          value: widget.repositorioAutenticacao,
        ),
        Provider<RepositorioPaciente>.value(value: widget.repositorioPaciente),
        Provider<RepositorioAgendamento>.value(
          value: widget.repositorioAgendamento,
        ),
        Provider<RepositorioConfiguracaoAgenda>.value(
          value: widget.repositorioConfiguracaoAgenda,
        ),
        Provider<RepositorioFeriados>.value(value: widget.repositorioFeriados),
        Provider<RepositorioBloqueios>.value(
          value: widget.repositorioBloqueios,
        ),
        Provider<RepositorioIndicadores>.value(
          value: widget.repositorioIndicadores,
        ),
        Provider<ServidorTesteAtivo?>.value(value: widget.servidorTeste),
        ChangeNotifierProvider<RepositorioSincronizacao>.value(
          value: widget.repositorioSincronizacao,
        ),
      ],
      child: MaterialApp.router(
        title: 'AgendaNexo',
        debugShowCheckedModeBanner: false,
        theme: TemaAplicativo.claro,
        routerConfig: _roteador,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Permite que pacotes ainda baseados em package:flutter/material.dart
        // (ex.: table_calendar) usem o mesmo tema e localização. É o caminho
        // oficial do material_ui durante a migração do ecossistema; remover
        // quando as dependências migrarem para package:material_ui.
        builder: (context, child) =>
            // ignore: deprecated_member_use
            MaterialUiCompatibilityBridge(child: child!),
      ),
    );
  }
}
