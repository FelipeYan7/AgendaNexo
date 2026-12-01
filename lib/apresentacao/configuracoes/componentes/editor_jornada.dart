import 'package:material_ui/material_ui.dart';

import '../../../dominio/modelos/jornada.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';
import '../../comum/componentes/mensagens.dart';
import '../controladores/controlador_configuracao_agenda.dart';

/// Horários de atendimento por dia da semana: liga/desliga o dia, edita,
/// acrescenta e remove intervalos.
class EditorJornada extends StatelessWidget {
  const EditorJornada({super.key, required this.controlador});

  final ControladorConfiguracaoAgenda controlador;

  @override
  Widget build(BuildContext context) {
    final jornada = controlador.configuracao.jornada;
    final horas = jornada.minutosNaSemana / 60;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Total: ${Formatadores.duracao(jornada.minutosNaSemana)} por semana'
          '${horas > 0 ? '' : ' (nenhum dia com atendimento)'}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: Espacos.sm),
        for (final dia in DiaSemana.todos)
          _CartaoDia(dia: dia, controlador: controlador),
      ],
    );
  }
}

class _CartaoDia extends StatelessWidget {
  const _CartaoDia({required this.dia, required this.controlador});

  final int dia;
  final ControladorConfiguracaoAgenda controlador;

  Future<void> _editar(
    BuildContext context,
    int indice,
    IntervaloJornada atual, {
    required bool inicio,
  }) async {
    final minutos = inicio ? atual.inicio : atual.fim;
    final escolhido = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (minutos ~/ 60) % 24, minute: minutos % 60),
      helpText: inicio ? 'Início do atendimento' : 'Fim do atendimento',
    );
    if (escolhido == null) return;
    final valor = escolhido.hour * 60 + escolhido.minute;
    controlador.alterarIntervalo(
      dia,
      indice,
      inicio
          ? IntervaloJornada(valor, atual.fim)
          : IntervaloJornada(atual.inicio, valor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jornada = controlador.configuracao.jornada;
    final intervalos = jornada.intervalosDo(dia);
    final atende = intervalos.isNotEmpty;
    final textos = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: Espacos.sm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Espacos.md,
          Espacos.xs,
          Espacos.xs,
          Espacos.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: Espacos.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(DiaSemana.nome(dia), style: textos.titleSmall),
                      if (DiaSemana.fimDeSemana(dia))
                        const _Etiqueta('Fim de semana'),
                      Text(
                        atende
                            ? Formatadores.duracao(jornada.minutosNo(dia))
                            : 'Sem atendimento',
                        style: textos.bodySmall,
                      ),
                    ],
                  ),
                ),
                Semantics(
                  label: 'Atende ${DiaSemana.nome(dia)}',
                  child: Switch(
                    value: atende,
                    onChanged: (v) =>
                        controlador.definirAtendimento(dia, atende: v),
                  ),
                ),
              ],
            ),
            for (final (indice, intervalo) in intervalos.indexed)
              Row(
                children: [
                  // Wrap: em telas estreitas o "até" e o fim descem de linha
                  // em vez de transbordar.
                  Expanded(
                    child: Wrap(
                      spacing: Espacos.sm,
                      runSpacing: Espacos.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _BotaoHora(
                          rotulo: 'Início',
                          valor: IntervaloJornada.horaDe(intervalo.inicio),
                          aoTocar: () =>
                              _editar(context, indice, intervalo, inicio: true),
                        ),
                        const Text('até'),
                        _BotaoHora(
                          rotulo: 'Fim',
                          valor: IntervaloJornada.horaDe(intervalo.fim),
                          aoTocar: () => _editar(
                            context,
                            indice,
                            intervalo,
                            inicio: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remover intervalo',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => controlador.removerIntervalo(dia, indice),
                  ),
                ],
              ),
            if (atende)
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      if (!controlador.adicionarIntervalo(dia)) {
                        Mensagens.erro(
                          context,
                          'Não há espaço para outro intervalo neste dia.',
                        );
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar intervalo'),
                  ),
                  if (!DiaSemana.fimDeSemana(dia))
                    TextButton.icon(
                      onPressed: () => controlador.repetirNosDiasUteis(dia),
                      icon: const Icon(Icons.copy_all_outlined),
                      label: const Text('Repetir nos dias úteis'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _BotaoHora extends StatelessWidget {
  const _BotaoHora({
    required this.rotulo,
    required this.valor,
    required this.aoTocar,
  });

  final String rotulo;
  final String valor;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$rotulo: $valor',
      excludeSemantics: true,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(72, 48),
          padding: const EdgeInsets.symmetric(horizontal: Espacos.md),
        ),
        onPressed: aoTocar,
        child: Text(valor),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espacos.sm, vertical: 2),
      decoration: BoxDecoration(
        color: CoresAplicativo.secundaria.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Raios.sm),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: CoresAplicativo.secundaria,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
