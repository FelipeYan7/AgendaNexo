import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../nucleo/tema/espacos.dart';
import '../../nucleo/validadores.dart';
import '../../dados/repositorios/repositorio_autenticacao.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/campo_texto.dart';
import '../comum/componentes/layout_autenticacao.dart';
import '../comum/componentes/mensagens.dart';
import 'controladores/controladores_autenticacao.dart';

/// Recuperação de senha em duas etapas: e-mail → código de 6 dígitos.
/// Após o código ser validado, o roteador leva à tela de nova senha.
class TelaRecuperacaoSenha extends StatefulWidget {
  const TelaRecuperacaoSenha({super.key});

  @override
  State<TelaRecuperacaoSenha> createState() => _TelaRecuperacaoSenhaState();
}

class _TelaRecuperacaoSenhaState extends State<TelaRecuperacaoSenha> {
  final _formulario = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _codigo = TextEditingController();
  late final _controlador = ControladorRecuperacaoSenha(
    context.read<RepositorioAutenticacao>(),
  );

  Future<void> _continuar() async {
    if (!_formulario.currentState!.validate()) return;
    if (_controlador.etapa == EtapaRecuperacao.informarEmail) {
      await _controlador.solicitarCodigo(_email.text);
    } else {
      await _controlador.verificarCodigo(_email.text, _codigo.text);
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
    return ListenableBuilder(
      listenable: _controlador,
      builder: (context, _) {
        final etapaCodigo =
            _controlador.etapa == EtapaRecuperacao.informarCodigo;
        return LayoutAutenticacao(
          mostrarVoltar: true,
          titulo: 'Recuperar senha',
          subtitulo: etapaCodigo
              ? 'Se houver uma conta com este e-mail, você receberá um código de 6 dígitos.'
              : 'Informe o e-mail da sua conta para receber um código.',
          filho: Form(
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
                  autofill: const [AutofillHints.email],
                  validador: Validadores.email,
                  habilitado: !_controlador.carregando && !etapaCodigo,
                  acaoTeclado: etapaCodigo
                      ? TextInputAction.next
                      : TextInputAction.done,
                  aoSubmeter: etapaCodigo ? null : (_) => _continuar(),
                ),
                if (etapaCodigo) ...[
                  const SizedBox(height: Espacos.md),
                  CampoTexto(
                    rotulo: 'Código recebido',
                    controller: _codigo,
                    icone: Icons.pin_outlined,
                    tipoTeclado: TextInputType.number,
                    acaoTeclado: TextInputAction.done,
                    autofill: const [AutofillHints.oneTimeCode],
                    formatadores: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 6,
                    validador: Validadores.codigoVerificacao,
                    habilitado: !_controlador.carregando,
                    aoSubmeter: (_) => _continuar(),
                  ),
                ],
                const SizedBox(height: Espacos.lg),
                BotaoPrimario(
                  rotulo: etapaCodigo ? 'Validar código' : 'Enviar código',
                  carregando: _controlador.carregando,
                  aoPressionar: _continuar,
                ),
                if (etapaCodigo) ...[
                  const SizedBox(height: Espacos.md),
                  TextButton(
                    onPressed: _controlador.carregando
                        ? null
                        : _controlador.voltarParaEmail,
                    child: const Text('Usar outro e-mail'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
