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
import '../../dados/servicos/servico_servidor_teste.dart';

class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _formulario = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  late final _controlador = ControladorLogin(
    context.read<RepositorioAutenticacao>(),
  );

  Future<void> _entrar() async {
    if (!_formulario.currentState!.validate()) return;
    final resultado = await _controlador.entrar(_email.text, _senha.text);
    if (!mounted) return;
    // Sucesso: o roteador redireciona sozinho para o início.
    if (resultado is Falha &&
        resultado.erro.tipo == TipoErro.emailNaoConfirmado) {
      context.push(Rotas.confirmarEmail, extra: _email.text.trim());
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      titulo: 'Bem-vindo(a) de volta',
      subtitulo: 'Entre para gerenciar sua agenda de atendimentos.',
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
                  controller: _senha,
                  icone: Icons.lock_outline,
                  senha: true,
                  acaoTeclado: TextInputAction.done,
                  autofill: const [AutofillHints.password],
                  validador: (v) =>
                      Validadores.obrigatorio(v, mensagem: 'Informe a senha.'),
                  habilitado: !_controlador.carregando,
                  aoSubmeter: (_) => _entrar(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _controlador.carregando
                        ? null
                        : () => context.push(Rotas.recuperarSenha),
                    child: const Text('Esqueci minha senha'),
                  ),
                ),
                const SizedBox(height: Espacos.sm),
                BotaoPrimario(
                  rotulo: 'Entrar',
                  carregando: _controlador.carregando,
                  aoPressionar: _entrar,
                ),
                const SizedBox(height: Espacos.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Flexible(child: Text('Ainda não tem conta?')),
                    TextButton(
                      onPressed: _controlador.carregando
                          ? null
                          : () => context.push(Rotas.cadastro),
                      child: const Text('Criar conta'),
                    ),
                  ],
                ),
                if (context.read<ServidorTesteAtivo?>() case final servidor?)
                  _ServidorTeste(servidor: servidor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Versão de teste: mostra o servidor em uso e permite trocá-lo.
class _ServidorTeste extends StatelessWidget {
  const _ServidorTeste({required this.servidor});

  final ServidorTesteAtivo servidor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Espacos.md),
      child: Column(
        children: [
          Text(
            'Versão de teste · servidor ${servidor.endereco}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          TextButton(
            onPressed: servidor.trocar,
            child: const Text('Trocar servidor'),
          ),
        ],
      ),
    );
  }
}
