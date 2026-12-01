import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../dados/repositorios/repositorio_configuracao_agenda.dart';
import '../../dominio/modelos/configuracao_agenda.dart';
import '../../nucleo/resultado.dart';
import '../../nucleo/tema/espacos.dart';
import '../comum/componentes/botao_primario.dart';
import '../comum/componentes/dialogo_confirmacao.dart';
import '../comum/componentes/estado_vazio.dart';
import '../comum/componentes/mensagens.dart';
import 'componentes/editor_jornada.dart';
import 'componentes/editor_limites_ocupacao.dart';
import 'controladores/controlador_configuracao_agenda.dart';

/// Configuração da agenda: jornada de atendimento, limites das cores de
/// ocupação, localidade (feriados regionais) e fuso horário.
class TelaConfiguracaoAgenda extends StatefulWidget {
  const TelaConfiguracaoAgenda({super.key});

  @override
  State<TelaConfiguracaoAgenda> createState() => _TelaConfiguracaoAgendaState();
}

class _TelaConfiguracaoAgendaState extends State<TelaConfiguracaoAgenda> {
  late final _controlador = ControladorConfiguracaoAgenda(
    context.read<RepositorioConfiguracaoAgenda>(),
  )..carregar();
  late final _municipio = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controlador.addListener(_sincronizarCampoMunicipio);
  }

  /// Preenche o campo de texto quando a configuração chega do banco.
  void _sincronizarCampoMunicipio() {
    final valor = _controlador.configuracao.municipio ?? '';
    if (_controlador.carregou && !_controlador.alterado) {
      if (_municipio.text != valor) _municipio.text = valor;
    }
  }

  @override
  void dispose() {
    _controlador.removeListener(_sincronizarCampoMunicipio);
    _controlador.dispose();
    _municipio.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final r = await _controlador.salvar();
    if (!mounted || r is! Sucesso) return;
    Mensagens.sucesso(context, 'Configuração da agenda salva.');
  }

  Future<void> _aoTentarSair(bool saiu, Object? _) async {
    if (saiu) return;
    final descartar = await confirmarAcao(
      context,
      titulo: 'Descartar alterações?',
      mensagem: 'As alterações na configuração da agenda não foram salvas.',
      acao: 'Descartar',
      destrutiva: true,
    );
    if (descartar && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controlador,
      builder: (context, _) => PopScope(
        canPop: !_controlador.alterado,
        onPopInvokedWithResult: _aoTentarSair,
        child: Scaffold(
          appBar: AppBar(title: const Text('Agenda')),
          body: SafeArea(child: _corpo(context)),
        ),
      ),
    );
  }

  Widget _corpo(BuildContext context) {
    if (_controlador.carregandoDados && !_controlador.carregou) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      );
    }
    if (_controlador.erroCarga case final erro? when !_controlador.carregou) {
      return EstadoVazio(
        icone: Icons.cloud_off_outlined,
        titulo: 'Não foi possível carregar a configuração',
        mensagem: erro.mensagem,
        acao: 'Tentar novamente',
        aoAgir: _controlador.carregar,
      );
    }

    final config = _controlador.configuracao;
    final textos = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(Espacos.lg),
          children: [
            Text('Horários de atendimento', style: textos.titleMedium),
            const SizedBox(height: Espacos.xs),
            Text(
              'Usados para calcular a ocupação da agenda. Atendimentos fora '
              'desses horários continuam permitidos.',
              style: textos.bodySmall,
            ),
            const SizedBox(height: Espacos.sm),
            EditorJornada(controlador: _controlador),
            const SizedBox(height: Espacos.lg),
            Text('Cores de ocupação', style: textos.titleMedium),
            const SizedBox(height: Espacos.xs),
            Text(
              'Percentual dos horários de atendimento do dia já ocupado por '
              'consultas (canceladas não contam).',
              style: textos.bodySmall,
            ),
            EditorLimitesOcupacao(
              limites: config.limites,
              aoAlterar: _controlador.definirLimites,
            ),
            const SizedBox(height: Espacos.lg),
            Text('Localidade e feriados', style: textos.titleMedium),
            const SizedBox(height: Espacos.sm),
            _Localidade(controlador: _controlador, municipio: _municipio),
            if (_controlador.erro case final erro?) ...[
              const SizedBox(height: Espacos.md),
              CaixaErro(erro.mensagem),
            ] else if (_controlador.erroValidacao case final aviso?) ...[
              const SizedBox(height: Espacos.md),
              CaixaErro(aviso),
            ],
            const SizedBox(height: Espacos.lg),
            BotaoPrimario(
              rotulo: _controlador.alterado
                  ? 'Salvar configuração'
                  : 'Nenhuma alteração',
              carregando: _controlador.carregando,
              aoPressionar: _controlador.alterado ? _salvar : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _Localidade extends StatelessWidget {
  const _Localidade({required this.controlador, required this.municipio});

  final ControladorConfiguracaoAgenda controlador;
  final TextEditingController municipio;

  @override
  Widget build(BuildContext context) {
    final config = controlador.configuracao;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String?>(
          initialValue: config.uf,
          decoration: const InputDecoration(
            labelText: 'Estado (UF)',
            prefixIcon: Icon(Icons.map_outlined),
          ),
          items: [
            const DropdownMenuItem(value: null, child: Text('Não informado')),
            for (final uf in ufsBrasil)
              DropdownMenuItem(value: uf, child: Text(uf)),
          ],
          onChanged: controlador.definirUf,
        ),
        const SizedBox(height: Espacos.md),
        TextField(
          controller: municipio,
          maxLength: 100,
          onChanged: controlador.definirMunicipio,
          decoration: const InputDecoration(
            labelText: 'Município (opcional)',
            prefixIcon: Icon(Icons.location_city_outlined),
            counterText: '',
          ),
        ),
        const SizedBox(height: Espacos.md),
        DropdownButtonFormField<String>(
          initialValue: config.fuso,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Fuso horário',
            prefixIcon: Icon(Icons.schedule),
          ),
          items: [
            for (final MapEntry(:key, :value) in fusosBrasil.entries)
              DropdownMenuItem(
                value: key,
                child: Text(value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (f) => controlador.definirFuso(f!),
        ),
        const SizedBox(height: Espacos.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: config.feriadosIndisponiveis,
          onChanged: controlador.definirFeriadosIndisponiveis,
          title: const Text('Não atendo em feriados'),
          subtitle: const Text(
            'Feriados deixam de contar como horário disponível na ocupação. '
            'Agendar em feriado continua permitido.',
          ),
        ),
      ],
    );
  }
}
