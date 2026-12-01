import 'package:material_ui/material_ui.dart';

import '../../../dominio/modelos/agendamento.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';
import 'descricao_bloqueio.dart';

typedef BuscarAtendimentos = Future<List<Agendamento>> Function(
  DadosBloqueio dados,
);

/// Abre o formulário de bloqueio (novo ou edição de [atual]). Mostra os
/// atendimentos já marcados no período, que serão mantidos. Devolve os
/// dados preenchidos ou `null` se o usuário cancelar.
Future<DadosBloqueio?> abrirFormularioBloqueio(
  BuildContext context, {
  BloqueioAgenda? atual,
  required BuscarAtendimentos atendimentosNoPeriodo,
  DateTime? hoje,
}) => showDialog<DadosBloqueio>(
  context: context,
  builder: (_) => _FormularioBloqueio(
    atual: atual,
    buscar: atendimentosNoPeriodo,
    hoje: hoje ?? DateTime.now(),
  ),
);

class _FormularioBloqueio extends StatefulWidget {
  const _FormularioBloqueio({
    required this.atual,
    required this.buscar,
    required this.hoje,
  });

  final BloqueioAgenda? atual;
  final BuscarAtendimentos buscar;
  final DateTime hoje;

  @override
  State<_FormularioBloqueio> createState() => _FormularioBloqueioState();
}

class _FormularioBloqueioState extends State<_FormularioBloqueio> {
  late final BloqueioAgenda? _atual = widget.atual;
  late final _motivo = TextEditingController(text: _atual?.motivo ?? '');
  late bool _diaInteiro = _atual?.diaInteiro ?? true;
  late DateTime _primeiro = _soData(_atual?.inicio ?? widget.hoje);
  late DateTime _ultimo = _atual?.diaInteiro ?? true
      ? (_atual?.ultimoDia ?? _primeiro)
      : _primeiro;
  late TimeOfDay _horaInicio = _atual == null || _atual.diaInteiro
      ? const TimeOfDay(hour: 8, minute: 0)
      : TimeOfDay.fromDateTime(_atual.inicio);
  late TimeOfDay _horaFim = _atual == null || _atual.diaInteiro
      ? const TimeOfDay(hour: 12, minute: 0)
      : TimeOfDay.fromDateTime(_atual.fim);

  String? _erro;
  List<Agendamento>? _atendimentos;
  int _consulta = 0;

  static DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _buscarAtendimentos();
  }

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  DadosBloqueio get _dados {
    if (_diaInteiro) {
      return DadosBloqueio.diasInteiros(
        primeiro: _primeiro,
        ultimo: _ultimo,
        motivo: _motivo.text,
      );
    }
    DateTime em(TimeOfDay h) => DateTime(
      _primeiro.year,
      _primeiro.month,
      _primeiro.day,
      h.hour,
      h.minute,
    );
    return DadosBloqueio(
      inicio: em(_horaInicio),
      fim: em(_horaFim),
      motivo: _motivo.text,
    );
  }

  /// Reconsulta os atendimentos do período; ignora respostas antigas.
  Future<void> _buscarAtendimentos() async {
    final id = ++_consulta;
    final lista = await widget.buscar(_dados);
    if (mounted && id == _consulta) setState(() => _atendimentos = lista);
  }

  void _alterarPeriodo(void Function() alteracao) {
    setState(() {
      alteracao();
      _erro = null;
      _atendimentos = null;
    });
    _buscarAtendimentos();
  }

  Future<void> _escolherDia({required bool primeiro}) async {
    final atual = primeiro ? _primeiro : _ultimo;
    final escolhido = await showDatePicker(
      context: context,
      initialDate: atual,
      firstDate: DateTime(widget.hoje.year - 1),
      lastDate: DateTime(widget.hoje.year + 3, 12, 31),
      helpText: primeiro ? 'Primeiro dia' : 'Último dia',
    );
    if (escolhido == null) return;
    _alterarPeriodo(() {
      if (primeiro) {
        _primeiro = escolhido;
        if (_ultimo.isBefore(_primeiro)) _ultimo = _primeiro;
      } else {
        _ultimo = escolhido;
        if (_ultimo.isBefore(_primeiro)) _primeiro = _ultimo;
      }
    });
  }

  Future<void> _escolherHora({required bool inicio}) async {
    final escolhida = await showTimePicker(
      context: context,
      initialTime: inicio ? _horaInicio : _horaFim,
      helpText: inicio ? 'Início do bloqueio' : 'Fim do bloqueio',
    );
    if (escolhida == null) return;
    _alterarPeriodo(() {
      if (inicio) {
        _horaInicio = escolhida;
      } else {
        _horaFim = escolhida;
      }
    });
  }

  void _confirmar() {
    final dados = _dados;
    final erro = dados.validar();
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.pop(context, dados);
  }

  Widget _botaoData(String rotulo, DateTime valor, VoidCallback aoTocar) =>
      OutlinedButton.icon(
        onPressed: aoTocar,
        icon: const Icon(Icons.calendar_today_outlined),
        label: Text('$rotulo: ${Formatadores.data(valor)}'),
      );

  Widget _botaoHora(String rotulo, TimeOfDay valor, VoidCallback aoTocar) =>
      OutlinedButton.icon(
        onPressed: aoTocar,
        icon: const Icon(Icons.schedule),
        label: Text('$rotulo: ${valor.format(context)}'),
      );

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final atendimentos = _atendimentos;
    return AlertDialog(
      title: Text(_atual == null ? 'Novo bloqueio' : 'Editar bloqueio'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Dia inteiro'),
              value: _diaInteiro,
              onChanged: (v) => _alterarPeriodo(() => _diaInteiro = v),
            ),
            if (_diaInteiro) ...[
              _botaoData('De', _primeiro, () => _escolherDia(primeiro: true)),
              const SizedBox(height: Espacos.sm),
              _botaoData('Até', _ultimo, () => _escolherDia(primeiro: false)),
            ] else ...[
              _botaoData('Dia', _primeiro, () => _escolherDia(primeiro: true)),
              const SizedBox(height: Espacos.sm),
              _botaoHora(
                'Início',
                _horaInicio,
                () => _escolherHora(inicio: true),
              ),
              const SizedBox(height: Espacos.sm),
              _botaoHora('Fim', _horaFim, () => _escolherHora(inicio: false)),
            ],
            const SizedBox(height: Espacos.md),
            TextField(
              controller: _motivo,
              maxLength: DadosBloqueio.tamanhoMaximoMotivo,
              decoration: const InputDecoration(
                labelText: 'Descrição (opcional)',
                hintText: 'Ex.: Férias, congresso',
                helperText: 'Não registre dados de pacientes.',
              ),
              onChanged: (_) => setState(() => _erro = null),
            ),
            if (_erro case final erro?) ...[
              const SizedBox(height: Espacos.sm),
              Text(erro, style: const TextStyle(color: CoresAplicativo.erro)),
            ],
            const SizedBox(height: Espacos.md),
            if (atendimentos == null)
              const LinearProgressIndicator()
            else if (atendimentos.isEmpty)
              Text(
                'Nenhum atendimento marcado neste período.',
                style: textos.bodySmall,
              )
            else ...[
              Text(
                'Atendimentos já marcados neste período. Eles não serão '
                'cancelados; remarque ou cancele pela agenda, se precisar:',
                style: textos.bodySmall?.copyWith(
                  color: CoresAplicativo.alerta,
                ),
              ),
              for (final a in atendimentos)
                Padding(
                  padding: const EdgeInsets.only(top: Espacos.xs),
                  child: Text(
                    '• ${descreverPeriodoBloqueio(a.inicio, a.fim)}'
                    '${a.paciente == null ? '' : ' · ${a.paciente!.nome}'}',
                    style: textos.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _confirmar, child: const Text('Salvar')),
      ],
    );
  }
}
