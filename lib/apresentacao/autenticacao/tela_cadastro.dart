import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../aplicativo/rotas.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/espacos.dart';
import '../../nucleo/validadores.dart';
import '../../dados/repositorios/repositorio_autenticacao.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/campo_texto.dart';
import '../comum/componentes/layout_autenticacao.dart';
import '../comum/componentes/mensagens.dart';
import 'controladores/controladores_autenticacao.dart';

class TelaCadastro extends StatefulWidget {
  const TelaCadastro({super.key});

  @override
  State<TelaCadastro> createState() => _TelaCadastroState();
}

class _TelaCadastroState extends State<TelaCadastro> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  late final _controlador = ControladorCadastro(
    context.read<RepositorioAutenticacao>(),
  );

  Future<void> _cadastrar() async {
    if (!_formulario.currentState!.validate()) return;
    final resultado = await _controlador.cadastrar(
      nome: _nome.text,
      email: _email.text,
      senha: _senha.text,
    );
    if (!mounted || resultado is! Sucesso) return;
    context.pushReplacement(Rotas.confirmarEmail, extra: _email.text.trim());
  }

  @override
  void dispose() {
    for (final c in [_nome, _email, _senha, _confirmacao]) {
      c.dispose();
    }
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      mostrarVoltar: true,
      titulo: 'Criar conta',
      subtitulo: 'Cadastre-se para organizar seus atendimentos.',
      filho: ListenableBuilder(
        listenable: _controlador,
        builder: (context, _) => Form(
          key: _formulario,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_controlador.erro != null) ...[
                  CaixaErro(_controlador.erro!.mensagem),
                  const SizedBox(height: Espacos.md),
                ],
                CampoTexto(
                  rotulo: 'Nome completo',
                  controller: _nome,
                  icone: Icons.person_outline,
                  tipoTeclado: TextInputType.name,
                  autofill: const [AutofillHints.name],
                  validador: Validadores.nome,
                  maxLength: 120,
                  habilitado: !_controlador.carregando,
                ),
                const SizedBox(height: Espacos.md),
                CampoTexto(
                  rotulo: 'E-mail',
                  controller: _email,
                  icone: Icons.mail_outline,
                  tipoTeclado: TextInputType.emailAddress,
                  autofill: const [AutofillHints.email],
                  validador: Validadores.email,
                  habilitado: !_controlador.carregando,
                ),
                const SizedBox(height: Espacos.md),
                CampoTexto(
                  rotulo: 'Senha',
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
                  rotulo: 'Confirmar senha',
                  controller: _confirmacao,
                  icone: Icons.lock_outline,
                  senha: true,
                  acaoTeclado: TextInputAction.done,
                  validador: Validadores.confirmacaoSenha(() => _senha.text),
                  habilitado: !_controlador.carregando,
                  aoSubmeter: (_) => _cadastrar(),
                ),
                const SizedBox(height: Espacos.lg),
                BotaoPrimario(
                  rotulo: 'Criar conta',
                  carregando: _controlador.carregando,
                  aoPressionar: _cadastrar,
                ),
                const SizedBox(height: Espacos.md),
                Text(
                  'Enviaremos um código de confirmação para o seu e-mail.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
