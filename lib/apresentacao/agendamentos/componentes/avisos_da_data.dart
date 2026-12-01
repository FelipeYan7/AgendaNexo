import 'package:material_ui/material_ui.dart';

import '../../../dominio/calendario/feriados.dart';
import '../../../dominio/modelos/bloqueio_agenda.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';

/// Avisos sobre a data escolhida no formulário de agendamento: bloqueios
/// (o horário dentro deles é recusado ao salvar) e feriados (só aviso).
class AvisosDaData extends StatelessWidget {
  const AvisosDaData({
    super.key,
    required this.data,
    required this.feriados,
    required this.bloqueios,
  });

  final DateTime data;
  final List<Feriado> feriados;
  final List<BloqueioAgenda> bloqueios;

  static String _motivo(BloqueioAgenda b) =>
      b.motivo == null ? '' : ' — ${b.motivo}';

  String _textoBloqueio(BloqueioAgenda b) {
    if (b.cobreDiaInteiro(data)) return 'Dia bloqueado na agenda${_motivo(b)}.';
    final t = b.trechoNoDia(data)!;
    return 'Bloqueio neste dia: '
        '${Formatadores.intervalo(t.inicio, t.fim)}${_motivo(b)}.';
  }

  Widget _linha(IconData icone, String rotulo, String texto, Color cor) =>
      Padding(
        padding: const EdgeInsets.only(top: Espacos.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 20, color: cor, semanticLabel: rotulo),
            const SizedBox(width: Espacos.sm),
            Expanded(
              child: Text(texto, style: TextStyle(color: cor)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in bloqueios)
          _linha(
            Icons.block,
            'Bloqueio',
            _textoBloqueio(b),
            CoresAplicativo.textoSecundario,
          ),
        for (final f in feriados)
          _linha(
            Icons.flag_outlined,
            'Aviso',
            'Atenção: ${f.nome} (${f.tipo.rotulo.toLowerCase()}). '
                'O agendamento é permitido.',
            CoresAplicativo.feriado,
          ),
      ],
    );
  }
}
