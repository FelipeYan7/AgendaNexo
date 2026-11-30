import 'package:material_ui/material_ui.dart';

import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Estrutura comum das telas de autenticação: marca, título, subtítulo e
/// conteúdo rolável, centralizado e com largura limitada em telas largas.
class LayoutAutenticacao extends StatelessWidget {
  const LayoutAutenticacao({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.filho,
    this.mostrarVoltar = false,
  });

  final String titulo;
  final String subtitulo;
  final Widget filho;
  final bool mostrarVoltar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: mostrarVoltar ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Espacos.lg,
              vertical: Espacos.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Espacos.larguraMaximaConteudo,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MarcaAplicativo(),
                  const SizedBox(height: Espacos.xl),
                  Text(
                    titulo,
                    style: textos.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Espacos.sm),
                  Text(
                    subtitulo,
                    style: textos.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Espacos.xl),
                  filho,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logotipo simples do AgendaNexo.
class MarcaAplicativo extends StatelessWidget {
  const MarcaAplicativo({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'AgendaNexo',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [CoresAplicativo.primaria, CoresAplicativo.secundaria],
              ),
              borderRadius: BorderRadius.circular(Raios.lg),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(height: Espacos.sm),
          Text(
            'AgendaNexo',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: CoresAplicativo.primaria),
          ),
        ],
      ),
    );
  }
}
