import 'package:material_ui/material_ui.dart';

import '../apresentacao/servidor_teste/controladores/controlador_servidor_teste.dart';
import '../apresentacao/servidor_teste/tela_servidor_teste.dart';
import '../nucleo/tema/tema_aplicativo.dart';

/// Raiz mostrada só na versão de teste, antes do app, enquanto o endereço
/// do Supabase local não foi informado.
class AplicativoServidorTeste extends StatelessWidget {
  const AplicativoServidorTeste({
    super.key,
    required this.controlador,
    required this.aoConcluir,
  });

  final ControladorServidorTeste controlador;
  final void Function(String url) aoConcluir;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgendaNexo',
      debugShowCheckedModeBanner: false,
      theme: TemaAplicativo.claro,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: TelaServidorTeste(controlador: controlador, aoConcluir: aoConcluir),
    );
  }
}
