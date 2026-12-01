import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formatação e normalização de textos exibidos ou digitados no app.
/// Datas usam o locale pt_BR (inicializado em `main.dart` e nos testes com
/// `initializeDateFormatting('pt_BR')`).
abstract final class Formatadores {
  /// "terça-feira, 1 de dezembro".
  static String diaPorExtenso(DateTime d) {
    final texto = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(d);
    return texto[0].toUpperCase() + texto.substring(1);
  }

  /// "ter., 01/12/2026".
  static String data(DateTime d) =>
      DateFormat('EEE, dd/MM/yyyy', 'pt_BR').format(d);

  /// "14:30".
  static String hora(DateTime d) => DateFormat.Hm('pt_BR').format(d);

  /// "14:30 – 15:20".
  static String intervalo(DateTime inicio, DateTime fim) =>
      '${hora(inicio)} – ${hora(fim)}';

  /// "42%"; entre 0 e 1 mostra "<1%" (não parece vazio quando há algo).
  static String percentual(double valor) =>
      valor > 0 && valor < 1 ? '<1%' : '${valor.round()}%';

  /// "50 min" ou "1 h 30 min".
  static String duracao(int minutos) {
    final h = minutos ~/ 60;
    final m = minutos % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  static final _naoDigito = RegExp(r'\D');

  static String apenasDigitos(String texto) => texto.replaceAll(_naoDigito, '');

  /// Telefone brasileiro com DDD: "(11) 98888-7777" ou "(11) 3333-4444".
  /// Valores fora do padrão são devolvidos como vieram.
  static String telefone(String digitos) {
    final d = apenasDigitos(digitos);
    if (d.length == 11) {
      return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
    }
    if (d.length == 10) {
      return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
    }
    return digitos;
  }

  /// Iniciais (até duas letras) para avatares: "Ana Souza" → "AS".
  static String iniciais(String nome) {
    final partes = nome.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (partes.isEmpty) return '?';
    final primeira = partes.first[0];
    final ultima = partes.length > 1 ? partes.last[0] : '';
    return (primeira + ultima).toUpperCase();
  }

  static const _acentos = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
    'ç': 'c', 'ñ': 'n',
  };

  /// Minúsculas e sem acentos, para buscas ("João" encontra "joao").
  static String normalizarBusca(String texto) {
    final saida = StringBuffer();
    for (final codigo in texto.toLowerCase().trim().runes) {
      final c = String.fromCharCode(codigo);
      saida.write(_acentos[c] ?? c);
    }
    return saida.toString();
  }
}

/// Máscara de telefone durante a digitação. Aceita só dígitos (até 11) e
/// exibe no formato "(11) 98888-7777"; o valor salvo é só dígitos.
class MascaraTelefone extends TextInputFormatter {
  const MascaraTelefone();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var d = Formatadores.apenasDigitos(newValue.text);
    if (d.length > 11) d = d.substring(0, 11);

    final saida = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 0) saida.write('(');
      if (i == 2) saida.write(') ');
      // Fixo (10 dígitos): 4+4; celular (11): 5+4. Enquanto digita, o hífen
      // fica após o 4º dígito do número e migra quando surge o 11º.
      final posHifen = d.length == 11 ? 7 : 6;
      if (i == posHifen) saida.write('-');
      saida.write(d[i]);
    }
    final texto = saida.toString();
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}
