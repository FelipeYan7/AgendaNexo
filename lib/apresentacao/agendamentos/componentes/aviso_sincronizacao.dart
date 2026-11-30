import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../nucleo/resultado.dart';
import '../../../nucleo/tema/espacos.dart';
import '../../../dados/repositorios/repositorio_sincronizacao.dart';
import '../../comum/componentes/mensagens.dart';

/// Faixa no topo da agenda quando há atendimentos aguardando envio ao
/// Google ou quando é preciso autorizar o acesso (ex.: página recarregada
/// na web). Some quando está tudo sincronizado ou a integração está off.
class AvisoSincronizacao extends StatelessWidget {
  const AvisoSincronizacao({super.key});

  @override
  Widget build(BuildContext context) {
    final sinc = context.watch<RepositorioSincronizacao>();
    final fila = sinc.pendentes + sinc.comErro;
    if (sinc.situacao != SituacaoGoogle.conectado ||
        (fila == 0 && !sinc.precisaAutorizar)) {
      return const SizedBox.shrink();
    }

    final texto = sinc.sincronizando
        ? 'Sincronizando com o Google Agenda...'
        : fila == 0
        ? 'Autorize o Google Agenda para manter a sincronização.'
        : fila == 1
        ? '1 atendimento aguardando envio ao Google Agenda.'
        : '$fila atendimentos aguardando envio ao Google Agenda.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(Espacos.md, Espacos.sm, Espacos.md, 0),
      child: Card(
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.only(left: Espacos.md),
          child: Row(
            children: [
              const Icon(Icons.cloud_upload_outlined, size: 20),
              const SizedBox(width: Espacos.sm),
              Expanded(child: Text(texto)),
              TextButton(
                onPressed: sinc.sincronizando
                    ? null
                    : () async {
                        final r = await sinc.sincronizar(interativo: true);
                        if (r case Falha(:final erro) when context.mounted) {
                          Mensagens.erro(context, erro.mensagem);
                        }
                      },
                child: const Text('Sincronizar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
