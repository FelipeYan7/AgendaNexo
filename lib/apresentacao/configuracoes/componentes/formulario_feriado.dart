import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../dominio/modelos/feriado_personalizado.dart';
import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/espacos.dart';

const _meses = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', //
  'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

/// Abre o formulário de feriado (novo ou edição de [atual]). Devolve os
/// dados preenchidos ou `null` se o usuário cancelar.
Future<DadosFeriado?> abrirFormularioFeriado(
  BuildContext context, {
  FeriadoPersonalizado? atual,
}) => showDialog<DadosFeriado>(
  context: context,
  builder: (_) => _FormularioFeriado(atual: atual),
);

class _FormularioFeriado extends StatefulWidget {
  const _FormularioFeriado({this.atual});

  final FeriadoPersonalizado? atual;

  @override
  State<_FormularioFeriado> createState() => _FormularioFeriadoState();
}

class _FormularioFeriadoState extends State<_FormularioFeriado> {
  late final _nome = TextEditingController(text: widget.atual?.nome ?? '');
  late AbrangenciaFeriado _abrangencia =
      widget.atual?.abrangencia ?? AbrangenciaFeriado.municipal;
  late bool _anual = widget.atual?.anual ?? true;
  late int _mes = widget.atual?.mes ?? widget.atual?.data?.month ?? 1;
  late int _dia = widget.atual?.dia ?? widget.atual?.data?.day ?? 1;
  late DateTime _data = widget.atual?.data ?? DateTime.now();
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Data do feriado',
    );
    if (escolhida != null) setState(() => _data = escolhida);
  }

  void _confirmar() {
    final dados = _anual
        ? DadosFeriado.anual(
            nome: _nome.text,
            abrangencia: _abrangencia,
            dia: _dia,
            mes: _mes,
          )
        : DadosFeriado.unico(
            nome: _nome.text,
            abrangencia: _abrangencia,
            data: _data,
          );
    final erro = dados.validar();
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.pop(context, dados);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.atual == null ? 'Novo feriado' : 'Editar feriado'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nome,
              maxLength: 80,
              autofocus: widget.atual == null,
              decoration: InputDecoration(
                labelText: 'Nome',
                hintText: 'Ex.: Aniversário da cidade',
                errorText: _erro,
                counterText: '',
              ),
              onChanged: (_) => setState(() => _erro = null),
            ),
            const SizedBox(height: Espacos.md),
            DropdownButtonFormField<AbrangenciaFeriado>(
              initialValue: _abrangencia,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: [
                for (final a in AbrangenciaFeriado.values)
                  DropdownMenuItem(value: a, child: Text(a.rotulo)),
              ],
              onChanged: (a) => setState(() => _abrangencia = a!),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Repete todo ano'),
              value: _anual,
              onChanged: (v) => setState(() => _anual = v),
            ),
            if (_anual)
              Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('dia-$_mes'),
                      initialValue: _dia,
                      decoration: const InputDecoration(labelText: 'Dia'),
                      items: [
                        for (var d = 1; d <= DadosFeriado.diasNoMes(_mes); d++)
                          DropdownMenuItem(value: d, child: Text('$d')),
                      ],
                      onChanged: (d) => setState(() => _dia = d!),
                    ),
                  ),
                  const SizedBox(width: Espacos.sm),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _mes,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Mês'),
                      items: [
                        for (var m = 1; m <= 12; m++)
                          DropdownMenuItem(
                            value: m,
                            child: Text(_meses[m - 1]),
                          ),
                      ],
                      onChanged: (m) => setState(() {
                        _mes = m!;
                        // Ajusta o dia se não existir no novo mês (31 → 30).
                        _dia = min(_dia, DadosFeriado.diasNoMes(_mes));
                      }),
                    ),
                  ),
                ],
              )
            else
              OutlinedButton.icon(
                onPressed: _escolherData,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(Formatadores.data(_data)),
              ),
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
