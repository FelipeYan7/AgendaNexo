import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../nucleo/resultado.dart';
import '../../nucleo/tema/espacos.dart';
import '../../nucleo/validadores.dart';
import '../../dados/repositorios/repositorio_autenticacao.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/campo_texto.dart';
import '../comum/componentes/layout_autenticacao.dart';
import '../comum/componentes/mensagens.dart';
import 'controladores/controladores_autenticacao.dart';

/// Confirmação do cadastro com o código de 6 dígitos enviado por e-mail.
class TelaConfirmacaoEmail extends StatefulWidget {
  const TelaConfirmacaoEmail({super.key, this.email});

  final String? email;

  @override
  State<TelaConfirmacaoEmail> createState() => _TelaConfirmacaoEmailState();
}

class _TelaConfirmacaoEmailState extends State<TelaConfirmacaoEmail> {
  final _formulario = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _codigo = TextEditingController();
  late final _controlador = ControladorConfirmacaoEmail(
    context.read<RepositorioAutenticacao>(),
  );

  Future<void> _confirmar() async {
    if (!_formulario.currentState!.validate()) return;
    await _controlador.confirmar(_email.text, _codigo.text);
    // Sucesso: a sessão é criada e o roteador leva ao início.
  }

  Future<void> _reenviar() async {
    final erroEmail = Validadores.email(_email.text);
    if (erroEmail != null) {
      Mensagens.erro(context, erroEmail);
      return;
    }
    final resultado = await _controlador.reenviar(_email.text);
    if (!mounted) return;
    if (resultado is Sucesso) {
      Mensagens.sucesso(context, 'Novo código enviado.');
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _codigo.dispose();
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      mostrarVoltar: true,
      titulo: 'Confirme seu e-mail',
      subtitulo: 'Digite o código de 6 dígitos que enviamos para o seu e-mail.',
      filho: ListenableBuilder(
        listenable: _controlador,
        builder: (context, _) => Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_controlador.erro != null) ...[
                CaixaErro(_controlador.erro!.mensagem),
                const SizedBox(height: Espacos.md),
              ],
              CampoTexto(
                rotulo: 'E-mail',
                controller: _email,
                icone: Icons.mail_outline,
                tipoTeclado: TextInputType.emailAddress,
                validador: Validadores.email,
                habilitado: !_controlador.carregando,
              ),
              const SizedBox(height: Espacos.md),
              CampoTexto(
                rotulo: 'Código de confirmação',
                controller: _codigo,
                icone: Icons.pin_outlined,
                tipoTeclado: TextInputType.number,
                acaoTeclado: TextInputAction.done,
                autofill: const [AutofillHints.oneTimeCode],
                formatadores: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                validador: Validadores.codigoVerificacao,
                habilitado: !_controlador.carregando,
                aoSubmeter: (_) => _confirmar(),
              ),
              const SizedBox(height: Espacos.lg),
              BotaoPrimario(
                rotulo: 'Confirmar',
                carregando: _controlador.carregando,
                aoPressionar: _confirmar,
              ),
              const SizedBox(height: Espacos.md),
              TextButton(
                onPressed: _controlador.podeReenviar ? _reenviar : null,
                child: Text(
                  _controlador.segundosParaReenvio > 0
                      ? 'Reenviar código em ${_controlador.segundosParaReenvio}s'
                      : 'Reenviar código',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
