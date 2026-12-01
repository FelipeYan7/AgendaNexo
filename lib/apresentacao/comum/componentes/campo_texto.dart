import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Campo de formulário padronizado. Com [senha] verdadeiro, oculta o texto
/// e exibe um botão acessível para mostrar/ocultar.
class CampoTexto extends StatefulWidget {
  const CampoTexto({
    super.key,
    required this.rotulo,
    this.controller,
    this.validador,
    this.icone,
    this.dica,
    this.tipoTeclado,
    this.acaoTeclado = TextInputAction.next,
    this.autofill,
    this.formatadores,
    this.senha = false,
    this.habilitado = true,
    this.aoSubmeter,
    this.maxLength,
  });

  final String rotulo;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validador;
  final IconData? icone;
  final String? dica;
  final TextInputType? tipoTeclado;
  final TextInputAction acaoTeclado;
  final Iterable<String>? autofill;
  final List<TextInputFormatter>? formatadores;
  final bool senha;
  final bool habilitado;
  final ValueChanged<String>? aoSubmeter;
  final int? maxLength;

  @override
  State<CampoTexto> createState() => _CampoTextoState();
}

class _CampoTextoState extends State<CampoTexto> {
  late bool _oculto = widget.senha;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.validador,
      enabled: widget.habilitado,
      obscureText: _oculto,
      enableSuggestions: !widget.senha,
      autocorrect: !widget.senha,
      keyboardType: widget.tipoTeclado,
      textInputAction: widget.acaoTeclado,
      autofillHints: widget.autofill,
      inputFormatters: widget.formatadores,
      onFieldSubmitted: widget.aoSubmeter,
      maxLength: widget.maxLength,
      // Revalida enquanto o usuário digita só se o campo já mostra um erro:
      // a mensagem some assim que o valor fica válido. O envio valida tudo.
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      decoration: InputDecoration(
        labelText: widget.rotulo,
        hintText: widget.dica,
        counterText: '',
        prefixIcon: widget.icone == null ? null : Icon(widget.icone),
        suffixIcon: widget.senha
            ? IconButton(
                tooltip: _oculto ? 'Mostrar senha' : 'Ocultar senha',
                icon: Icon(
                  _oculto
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _oculto = !_oculto),
              )
            : null,
      ),
    );
  }
}
