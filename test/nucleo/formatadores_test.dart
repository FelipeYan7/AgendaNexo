import 'package:agenda_nexo/nucleo/formatadores.dart';
import 'package:agenda_nexo/nucleo/validadores.dart';
import 'package:agenda_nexo/dominio/modelos/paciente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('datas e horas (pt_BR)', () {
    final d = DateTime(2026, 12, 1, 14, 30);
    test('dia por extenso começa com maiúscula', () {
      expect(Formatadores.diaPorExtenso(d), 'Terça-feira, 1 de dezembro');
    });
    test('data, hora e intervalo', () {
      expect(Formatadores.data(d), 'ter., 01/12/2026');
      expect(Formatadores.hora(d), '14:30');
      expect(
        Formatadores.intervalo(d, d.add(const Duration(minutes: 50))),
        '14:30 – 15:20',
      );
    });
    test('duração', () {
      expect(Formatadores.duracao(50), '50 min');
      expect(Formatadores.duracao(60), '1 h');
      expect(Formatadores.duracao(90), '1 h 30 min');
    });
    test('percentual: abaixo de 1% não aparece como zero', () {
      expect(Formatadores.percentual(0), '0%');
      expect(Formatadores.percentual(0.4), '<1%');
      expect(Formatadores.percentual(42.6), '43%');
      expect(Formatadores.percentual(111.1), '111%');
    });
  });

  group('Formatadores.telefone', () {
    test('celular e fixo', () {
      expect(Formatadores.telefone('11988887777'), '(11) 98888-7777');
      expect(Formatadores.telefone('1133334444'), '(11) 3333-4444');
    });
    test('fora do padrão volta como veio', () {
      expect(Formatadores.telefone('123'), '123');
    });
  });

  test('iniciais', () {
    expect(Formatadores.iniciais('Ana Maria Souza'), 'AS');
    expect(Formatadores.iniciais('  joão '), 'J');
    expect(Formatadores.iniciais(''), '?');
  });

  test('normalizarBusca ignora acentos e maiúsculas', () {
    expect(
      Formatadores.normalizarBusca(' Conceição ÁVILA '),
      'conceicao avila',
    );
  });

  group('MascaraTelefone', () {
    String digitar(String texto) => const MascaraTelefone()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: texto))
        .text;

    test('formata enquanto digita', () {
      expect(digitar('1'), '(1');
      expect(digitar('119'), '(11) 9');
      expect(digitar('1133334444'), '(11) 3333-4444');
      expect(digitar('11988887777'), '(11) 98888-7777');
    });
    test('descarta letras e excesso de dígitos', () {
      expect(digitar('11a98888-7777999'), '(11) 98888-7777');
    });
  });

  group('Validadores.telefone', () {
    test('aceita fixo e celular com ou sem máscara', () {
      expect(Validadores.telefone('1133334444'), isNull);
      expect(Validadores.telefone('(11) 98888-7777'), isNull);
    });
    test('rejeita vazio, tamanho errado e DDD inválido', () {
      expect(Validadores.telefone(''), 'Informe o telefone.');
      expect(Validadores.telefone('98888777'), contains('DDD'));
      expect(Validadores.telefone('0198888777'), 'DDD inválido.');
      expect(Validadores.telefone('11888887777'), contains('9'));
    });
  });

  test('DadosPaciente normaliza para o formato do banco', () {
    final d = DadosPaciente(
      nome: '  Ana   Fictícia ',
      telefone: '(11) 98888-7777',
      email: ' Ana@Exemplo.TEST ',
    );
    expect(d.paraMapa(), {
      'nome': 'Ana Fictícia',
      'telefone': '11988887777',
      'email': 'ana@exemplo.test',
    });
    expect(
      DadosPaciente(nome: 'Bia', telefone: '1133334444', email: '  ').email,
      isNull,
    );
  });
}
