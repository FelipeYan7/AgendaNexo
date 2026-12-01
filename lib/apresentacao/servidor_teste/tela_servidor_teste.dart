import 'package:material_ui/material_ui.dart';

import '../../nucleo/tema/espacos.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/layout_autenticacao.dart';
import '../comum/componentes/mensagens.dart';
import 'controladores/controlador_servidor_teste.dart';

/// Versão de TESTE: pede o endereço do computador que roda o Supabase
/// local (celular e computador na mesma rede Wi-Fi).
class TelaServidorTeste extends StatefulWidget {
  const TelaServidorTeste({
    super.key,
    required this.controlador,
    required this.aoConcluir,
  });

  final ControladorServidorTeste controlador;
  final void Function(String url) aoConcluir;

  @override
  State<TelaServidorTeste> createState() => _TelaServidorTesteState();
}

class _TelaServidorTesteState extends State<TelaServidorTeste> {
  ControladorServidorTeste get _controlador => widget.controlador;

  Future<void> _confirmar() async {
    final url = await _controlador.confirmar();
    if (url != null && mounted) widget.aoConcluir(url);
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return LayoutAutenticacao(
      titulo: 'Servidor de teste',
      subtitulo:
          'Esta é a versão de teste do AgendaNexo. Informe o endereço do '
          'computador que está rodando o Supabase local.',
      filho: ListenableBuilder(
        listenable: _controlador,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_controlador.erro case final erro?) ...[
              CaixaErro(erro.mensagem),
              const SizedBox(height: Espacos.md),
            ],
            TextField(
              enabled: !_controlador.carregando,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Endereço do computador',
                hintText: 'Ex.: 192.168.0.15',
                prefixIcon: Icon(Icons.dns_outlined),
              ),
              onChanged: _controlador.alterar,
              onSubmitted: (_) => _confirmar(),
            ),
            const SizedBox(height: Espacos.sm),
            Text(
              'O celular e o computador precisam estar na mesma rede Wi-Fi. '
              'No Windows, o endereço aparece no comando ipconfig '
              '("Endereço IPv4").',
              style: textos.bodySmall,
            ),
            const SizedBox(height: Espacos.lg),
            BotaoPrimario(
              rotulo: 'Conectar',
              carregando: _controlador.carregando,
              aoPressionar: _confirmar,
            ),
          ],
        ),
      ),
    );
  }
}
