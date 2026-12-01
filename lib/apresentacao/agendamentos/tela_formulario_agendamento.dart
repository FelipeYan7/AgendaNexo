import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../nucleo/formatadores.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/espacos.dart';
import '../../dados/repositorios/repositorio_agendamento.dart';
import '../../dados/repositorios/repositorio_bloqueios.dart';
import '../../dados/repositorios/repositorio_feriados.dart';
import '../../dados/repositorios/repositorio_paciente.dart';
import '../../dados/repositorios/repositorio_sincronizacao.dart';
import '../../dominio/modelos/agendamento.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/mensagens.dart';
import 'componentes/avisos_da_data.dart';
import 'componentes/confirmar_exclusao.dart';
import 'componentes/seletor_paciente.dart';
import 'controladores/controlador_formulario_agendamento.dart';
import '../comum/componentes/campo_seletor.dart';

/// Tela de agendamento (Tela 2): cria (sem [agendamentoId]) ou edita na
/// mesma tela (RF10). Fecha devolvendo `true` quando algo mudou.
class TelaFormularioAgendamento extends StatefulWidget {
  const TelaFormularioAgendamento({
    super.key,
    this.agendamentoId,
    this.inicial,
    this.diaInicial,
  });

  final String? agendamentoId;
  final Agendamento? inicial;
  final DateTime? diaInicial;

  @override
  State<TelaFormularioAgendamento> createState() =>
      _TelaFormularioAgendamentoState();
}

class _TelaFormularioAgendamentoState extends State<TelaFormularioAgendamento> {
  late final _controlador = ControladorFormularioAgendamento(
    context.read<RepositorioAgendamento>(),
    context.read<RepositorioPaciente>(),
    feriados: context.read<RepositorioFeriados>(),
    bloqueios: context.read<RepositorioBloqueios>(),
    agendamentoId: widget.agendamentoId,
    inicial: widget.inicial,
    diaInicial: widget.diaInicial,
  )..carregar();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _escolherPaciente() async {
    final p = await escolherPaciente(
      context,
      _controlador.pacientesDisponiveis,
    );
    if (p != null) _controlador.escolherPaciente(p);
  }

  Future<void> _escolherData() async {
    final primeiro = _controlador.data.isBefore(_controlador.hoje)
        ? _controlador.data
        : _controlador.hoje;
    final d = await showDatePicker(
      context: context,
      initialDate: _controlador.data,
      firstDate: primeiro,
      lastDate: _controlador.hoje.add(const Duration(days: 730)),
      helpText: 'Data do atendimento',
    );
    if (d != null) _controlador.escolherData(d);
  }

  Future<void> _escolherHorario() async {
    final atual = _controlador.horario;
    final t = await showTimePicker(
      context: context,
      initialTime: atual == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: atual.hora, minute: atual.minuto),
      helpText: 'Horário de início',
    );
    if (t != null) {
      _controlador.escolherHorario((hora: t.hour, minuto: t.minute));
    }
  }

  Future<void> _salvar() async {
    final r = await _controlador.salvar();
    if (!mounted || r is! Sucesso) return;
    // O agendamento já está salvo no Supabase (fonte de verdade); o envio
    // ao Google acontece em segundo plano.
    context.read<RepositorioSincronizacao>().sincronizar();
    Mensagens.sucesso(
      context,
      _controlador.edicao ? 'Agendamento atualizado.' : 'Agendamento criado.',
    );
    context.pop(true);
  }

  Future<void> _excluir() async {
    final a = _controlador.original;
    if (a == null || !await confirmarExclusao(context, a)) return;
    final r = await _controlador.excluir();
    if (!mounted || r is! Sucesso) return;
    context.read<RepositorioSincronizacao>().sincronizar();
    Mensagens.sucesso(context, 'Agendamento excluído.');
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controlador,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            _controlador.edicao ? 'Editar agendamento' : 'Novo agendamento',
          ),
          actions: [
            if (_controlador.original != null)
              IconButton(
                tooltip: 'Excluir agendamento',
                icon: const Icon(Icons.delete_outline),
                onPressed: _controlador.carregando ? null : _excluir,
              ),
          ],
        ),
        body: SafeArea(child: _corpo(context)),
      ),
    );
  }

  Widget _corpo(BuildContext context) {
    if (_controlador.carregandoDados) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      );
    }
    if (_controlador.erroCarga case final erro?) {
      final recuperavel = erro.tipo != TipoErro.naoEncontrado;
      return EstadoVazio(
        icone: Icons.event_busy_outlined,
        titulo: 'Não foi possível abrir o agendamento',
        mensagem: erro.mensagem,
        acao: recuperavel ? 'Tentar novamente' : null,
        aoAgir: recuperavel ? _controlador.carregar : null,
      );
    }

    final inicio = _controlador.inicio;
    final fim = _controlador.fim;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Espacos.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: Espacos.larguraMaximaConteudo,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CampoSeletor(
                rotulo: 'Paciente',
                icone: Icons.person_outline,
                valor: _controlador.paciente?.nome,
                detalhe: _controlador.paciente == null
                    ? null
                    : Formatadores.telefone(_controlador.paciente!.telefone),
                vazio: 'Escolher paciente',
                aoTocar: _escolherPaciente,
              ),
              const SizedBox(height: Espacos.md),
              CampoSeletor(
                rotulo: 'Data',
                icone: Icons.calendar_today_outlined,
                valor: Formatadores.data(_controlador.data),
                aoTocar: _escolherData,
              ),
              AvisosDaData(
                data: _controlador.data,
                feriados: _controlador.feriadosNaData,
                bloqueios: _controlador.bloqueiosNaData,
              ),
              const SizedBox(height: Espacos.md),
              CampoSeletor(
                rotulo: 'Horário de início',
                icone: Icons.schedule,
                valor: inicio == null ? null : Formatadores.hora(inicio),
                vazio: 'Escolher horário',
                aoTocar: _escolherHorario,
              ),
              const SizedBox(height: Espacos.md),
              DropdownButtonFormField<int>(
                initialValue: _controlador.duracaoMinutos,
                decoration: const InputDecoration(
                  labelText: 'Duração',
                  prefixIcon: Icon(Icons.timelapse),
                ),
                items: [
                  for (final m in _controlador.duracoes)
                    DropdownMenuItem(
                      value: m,
                      child: Text(Formatadores.duracao(m)),
                    ),
                ],
                onChanged: (m) => _controlador.escolherDuracao(m!),
              ),
              if (inicio != null && fim != null) ...[
                const SizedBox(height: Espacos.sm),
                Text(
                  'Das ${Formatadores.intervalo(inicio, fim)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              if (_controlador.edicao) ...[
                const SizedBox(height: Espacos.md),
                DropdownButtonFormField<StatusAgendamento>(
                  initialValue: _controlador.status,
                  decoration: const InputDecoration(
                    labelText: 'Situação',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: [
                    for (final s in StatusAgendamento.values)
                      DropdownMenuItem(value: s, child: Text(s.rotulo)),
                  ],
                  onChanged: (s) => _controlador.escolherStatus(s!),
                ),
              ],
              if (_controlador.erro case final erro?) ...[
                const SizedBox(height: Espacos.md),
                CaixaErro(erro.mensagem),
              ],
              const SizedBox(height: Espacos.lg),
              BotaoPrimario(
                rotulo: _controlador.edicao ? 'Salvar alterações' : 'Agendar',
                carregando: _controlador.carregando,
                aoPressionar: _salvar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
