import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../nucleo/formatadores.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/espacos.dart';
import '../../nucleo/validadores.dart';
import '../../dados/repositorios/repositorio_paciente.dart';
import '../../dominio/modelos/paciente.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/campo_texto.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/mensagens.dart';
import 'controladores/controlador_formulario_paciente.dart';
import '../comum/componentes/dialogo_confirmacao.dart';

enum _AcaoPaciente { alternarAtivo, excluir }

/// Cadastro (sem [pacienteId]) e edição de paciente. Ao concluir, fecha
/// devolvendo o [Paciente] salvo (ou `true` após excluir); quem abriu
/// recarrega seus dados quando o retorno não é nulo.
class TelaFormularioPaciente extends StatefulWidget {
  const TelaFormularioPaciente({super.key, this.pacienteId, this.inicial});

  final String? pacienteId;
  final Paciente? inicial;

  @override
  State<TelaFormularioPaciente> createState() => _TelaFormularioPacienteState();
}

class _TelaFormularioPacienteState extends State<TelaFormularioPaciente> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  final _email = TextEditingController();
  late final _controlador = ControladorFormularioPaciente(
    context.read<RepositorioPaciente>(),
    pacienteId: widget.pacienteId,
    inicial: widget.inicial,
  )..carregar();
  bool _preenchido = false;

  @override
  void dispose() {
    _controlador.dispose();
    _nome.dispose();
    _telefone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _preencher(Paciente p) {
    _nome.text = p.nome;
    _telefone.text = const MascaraTelefone()
        .formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(text: p.telefone),
        )
        .text;
    _email.text = p.email ?? '';
    _preenchido = true;
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    final resultado = await _controlador.salvar(
      nome: _nome.text,
      telefone: _telefone.text,
      email: _email.text,
    );
    if (!mounted || resultado is! Sucesso<Paciente>) return;
    Mensagens.sucesso(
      context,
      _controlador.edicao ? 'Paciente atualizado.' : 'Paciente cadastrado.',
    );
    context.pop(resultado.valor);
  }

  Future<void> _aoEscolher(_AcaoPaciente acao) async {
    final p = _controlador.paciente!;
    switch (acao) {
      case _AcaoPaciente.alternarAtivo:
        final confirmou = await confirmarAcao(
          context,
          titulo: p.ativo ? 'Desativar paciente?' : 'Reativar paciente?',
          mensagem: p.ativo
              ? 'O paciente deixa de aparecer na lista principal e na escolha '
                    'de novos agendamentos. O histórico é mantido.'
              : 'O paciente volta a aparecer nas listas.',
          acao: p.ativo ? 'Desativar' : 'Reativar',
        );
        if (!confirmou) return;
        final r = await _controlador.alternarAtivo();
        if (!mounted || r is! Sucesso<Paciente>) return;
        Mensagens.sucesso(
          context,
          r.valor.ativo ? 'Paciente reativado.' : 'Paciente desativado.',
        );
        context.pop(r.valor);
      case _AcaoPaciente.excluir:
        final confirmou = await confirmarAcao(
          context,
          titulo: 'Excluir paciente?',
          mensagem:
              'Os dados de ${p.nome} serão apagados definitivamente. '
              'Esta ação não pode ser desfeita.',
          acao: 'Excluir',
          destrutiva: true,
        );
        if (!confirmou) return;
        final r = await _controlador.excluir();
        if (!mounted || r is! Sucesso) return;
        Mensagens.sucesso(context, 'Paciente excluído.');
        context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controlador,
      builder: (context, _) {
        final p = _controlador.paciente;
        if (p != null && !_preenchido) _preencher(p);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _controlador.edicao ? 'Editar paciente' : 'Novo paciente',
            ),
            actions: [
              if (p != null)
                PopupMenuButton<_AcaoPaciente>(
                  tooltip: 'Mais ações',
                  enabled: !_controlador.carregando,
                  onSelected: _aoEscolher,
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _AcaoPaciente.alternarAtivo,
                      child: Text(p.ativo ? 'Desativar' : 'Reativar'),
                    ),
                    const PopupMenuItem(
                      value: _AcaoPaciente.excluir,
                      child: Text('Excluir'),
                    ),
                  ],
                ),
            ],
          ),
          body: SafeArea(child: _corpo(context)),
        );
      },
    );
  }

  Widget _corpo(BuildContext context) {
    if (_controlador.carregandoDados) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      );
    }
    if (_controlador.erroCarga case final erro?) {
      return EstadoVazio(
        icone: Icons.person_off_outlined,
        titulo: 'Paciente indisponível',
        mensagem: erro.mensagem,
        acao: erro.tipo == TipoErro.naoEncontrado ? null : 'Tentar novamente',
        aoAgir: erro.tipo == TipoErro.naoEncontrado
            ? null
            : _controlador.carregar,
      );
    }

    final textos = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Espacos.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: Espacos.larguraMaximaConteudo,
          ),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_controlador.paciente?.ativo == false) ...[
                  const Chip(
                    avatar: Icon(Icons.visibility_off_outlined),
                    label: Text('Paciente inativo'),
                  ),
                  const SizedBox(height: Espacos.md),
                ],
                CampoTexto(
                  rotulo: 'Nome completo',
                  controller: _nome,
                  icone: Icons.person_outline,
                  validador: Validadores.nome,
                  maxLength: 120,
                ),
                const SizedBox(height: Espacos.md),
                CampoTexto(
                  rotulo: 'Telefone',
                  dica: '(11) 98888-7777',
                  controller: _telefone,
                  icone: Icons.phone_outlined,
                  tipoTeclado: TextInputType.phone,
                  formatadores: const [MascaraTelefone()],
                  validador: Validadores.telefone,
                ),
                const SizedBox(height: Espacos.md),
                CampoTexto(
                  rotulo: 'E-mail (opcional)',
                  controller: _email,
                  icone: Icons.mail_outline,
                  tipoTeclado: TextInputType.emailAddress,
                  validador: Validadores.emailOpcional,
                  acaoTeclado: TextInputAction.done,
                  aoSubmeter: (_) => _salvar(),
                  maxLength: 254,
                ),
                const SizedBox(height: Espacos.md),
                Text(
                  'Registre apenas dados de contato. Não inclua informações '
                  'clínicas.',
                  style: textos.bodySmall,
                ),
                if (_controlador.erro case final erro?) ...[
                  const SizedBox(height: Espacos.md),
                  CaixaErro(erro.mensagem),
                ],
                const SizedBox(height: Espacos.lg),
                BotaoPrimario(
                  rotulo: _controlador.edicao
                      ? 'Salvar alterações'
                      : 'Cadastrar',
                  carregando: _controlador.carregando,
                  aoPressionar: _salvar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
