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

/// Definição de nova senha após validar o código de recuperação.
class TelaNovaSenha extends StatefulWidget {
  const TelaNovaSenha({super.key});

  @override
  State<TelaNovaSenha> createState() => _TelaNovaSenhaState();
}

class _TelaNovaSenhaState extends State<TelaNovaSenha> {
  final _formulario = GlobalKey<FormState>();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  late final _controlador = ControladorNovaSenha(
    context.read<RepositorioAutenticacao>(),
  );

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    final mensageiro = ScaffoldMessenger.of(context);
    final resultado = await _controlador.salvar(_senha.text);
    if (resultado is Sucesso) {
      // A tela é substituída pelo início; o mensageiro raiz continua válido.
      mensageiro.showSnackBar(
        const SnackBar(content: Text('Senha alterada com sucesso.')),
      );
    }
  }

  @override
  void dispose() {
    _senha.dispose();
    _confirmacao.dispose();
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      titulo: 'Defina uma nova senha',
      subtitulo: 'Código validado. Escolha a nova senha da sua conta.',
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
                rotulo: 'Nova senha',
                dica: 'Mínimo de 8 caracteres, com letras e números',
                controller: _senha,
                icone: Icons.lock_outline,
                senha: true,
                autofill: const [AutofillHints.newPassword],
                validador: Validadores.senha,
                habilitado: !_controlador.carregando,
              ),
              const SizedBox(height: Espacos.md),
              CampoTexto(
                rotulo: 'Confirmar nova senha',
                controller: _confirmacao,
                icone: Icons.lock_outline,
                senha: true,
                acaoTeclado: TextInputAction.done,
                validador: Validadores.confirmacaoSenha(() => _senha.text),
                habilitado: !_controlador.carregando,
                aoSubmeter: (_) => _salvar(),
              ),
              const SizedBox(height: Espacos.lg),
              BotaoPrimario(
                rotulo: 'Salvar nova senha',
                carregando: _controlador.carregando,
                aoPressionar: _salvar,
              ),
              const SizedBox(height: Espacos.md),
              TextButton(
                onPressed: _controlador.carregando
                    ? null
                    : _controlador.cancelar,
                child: const Text('Cancelar e sair'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
