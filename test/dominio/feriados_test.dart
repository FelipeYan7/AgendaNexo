import 'package:agenda_nexo/dominio/calendario/feriados.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Páscoa', () {
    test('confere com datas conhecidas, incluindo os extremos', () {
      final conhecidas = {
        2000: DateTime(2000, 4, 23),
        2008: DateTime(2008, 3, 23), // uma das mais cedo
        2019: DateTime(2019, 4, 21),
        2024: DateTime(2024, 3, 31),
        2025: DateTime(2025, 4, 20),
        2026: DateTime(2026, 4, 5),
        2027: DateTime(2027, 3, 28),
        2038: DateTime(2038, 4, 25), // a mais tarde possível
      };
      conhecidas.forEach((ano, data) {
        expect(CalendarioFeriados.pascoa(ano), data, reason: '$ano');
      });
    });
  });

  group('Feriados nacionais', () {
    test('2026 confere com a Portaria MGI nº 11.460/2025', () {
      final lista = CalendarioFeriados.nacionais(2026);
      final nacionais = {
        for (final f in lista)
          if (f.tipo == TipoFeriado.nacional) f.data: f.nome,
      };
      expect(nacionais, {
        DateTime(2026, 1, 1): 'Confraternização Universal',
        DateTime(2026, 4, 3): 'Paixão de Cristo',
        DateTime(2026, 4, 21): 'Tiradentes',
        DateTime(2026, 5, 1): 'Dia do Trabalho',
        DateTime(2026, 9, 7): 'Independência do Brasil',
        DateTime(2026, 10, 12): 'Nossa Senhora Aparecida',
        DateTime(2026, 11, 2): 'Finados',
        DateTime(2026, 11, 15): 'Proclamação da República',
        DateTime(2026, 11, 20): 'Dia Nacional de Zumbi e da Consciência Negra',
        DateTime(2026, 12, 25): 'Natal',
      });
      final facultativos = [
        for (final f in lista)
          if (f.tipo == TipoFeriado.facultativo) f.data,
      ];
      expect(facultativos, [
        DateTime(2026, 2, 16), // Carnaval
        DateTime(2026, 2, 17), // Carnaval
        DateTime(2026, 2, 18), // Quarta-feira de Cinzas
        DateTime(2026, 6, 4), // Corpus Christi
      ]);
    });

    test('datas móveis de 2025 (Páscoa em 20/04)', () {
      final datas = {
        for (final f in CalendarioFeriados.nacionais(2025)) f.nome: f.data,
      };
      expect(datas['Paixão de Cristo'], DateTime(2025, 4, 18));
      expect(datas['Quarta-feira de Cinzas'], DateTime(2025, 3, 5));
      expect(datas['Corpus Christi'], DateTime(2025, 6, 19));
    });

    test('Consciência Negra é feriado nacional só a partir de 2024', () {
      bool tem(int ano) =>
          CalendarioFeriados.nacionais(ano)
              .any((f) => f.data == DateTime(ano, 11, 20));
      expect(tem(2023), isFalse);
      expect(tem(2024), isTrue);
    });

    test('ponto facultativo não torna o dia indisponível', () {
      final carnaval = CalendarioFeriados.nacionais(2026)
          .firstWhere((f) => f.nome == 'Carnaval');
      expect(carnaval.diaIndisponivel, isFalse);
      final natal = CalendarioFeriados.nacionais(2026)
          .firstWhere((f) => f.nome == 'Natal');
      expect(natal.diaIndisponivel, isTrue);
    });
  });

  group('Feriados personalizados', () {
    const aniversario = FeriadoPersonalizado(
      id: 'f1',
      nome: 'Aniversário da cidade',
      abrangencia: AbrangenciaFeriado.municipal,
      dia: 28,
      mes: 7,
    );
    final ponte = FeriadoPersonalizado(
      id: 'f2',
      nome: 'Folga',
      abrangencia: AbrangenciaFeriado.pessoal,
      data: DateTime(2026, 12, 24),
    );
    const bissexto = FeriadoPersonalizado(
      id: 'f3',
      nome: 'Dia raro',
      abrangencia: AbrangenciaFeriado.pessoal,
      dia: 29,
      mes: 2,
    );

    test('anual ocorre todo ano; data única só no próprio ano', () {
      expect(aniversario.ocorrenciaEm(2026)?.data, DateTime(2026, 7, 28));
      expect(aniversario.ocorrenciaEm(2031)?.data, DateTime(2031, 7, 28));
      expect(aniversario.ocorrenciaEm(2026)?.tipo, TipoFeriado.municipal);
      expect(ponte.ocorrenciaEm(2026)?.data, DateTime(2026, 12, 24));
      expect(ponte.ocorrenciaEm(2027), isNull);
    });

    test('29/02 anual só aparece em ano bissexto', () {
      expect(bissexto.ocorrenciaEm(2028)?.data, DateTime(2028, 2, 29));
      expect(bissexto.ocorrenciaEm(2026), isNull);
    });

    test(
      'período junta nacionais e personalizados, inclusive na virada do ano',
      () {
        final mapa = CalendarioFeriados.noPeriodo(
          DateTime(2026, 12, 20),
          DateTime(2027, 1, 5),
          [aniversario, ponte],
        );
        expect(mapa.keys, [
          DateTime(2026, 12, 24),
          DateTime(2026, 12, 25),
          DateTime(2027, 1, 1),
        ]);
        expect(mapa[DateTime(2026, 12, 24)]!.single.nome, 'Folga');
      },
    );

    test('dia com feriado nacional e municipal guarda os dois', () {
      const tiradentesLocal = FeriadoPersonalizado(
        id: 'f4',
        nome: 'Padroeiro',
        abrangencia: AbrangenciaFeriado.municipal,
        dia: 21,
        mes: 4,
      );
      final mapa = CalendarioFeriados.noPeriodo(
        DateTime(2026, 4, 21),
        DateTime(2026, 4, 21),
        [tiradentesLocal],
      );
      expect(mapa[DateTime(2026, 4, 21)]!.map((f) => f.nome), [
        'Tiradentes',
        'Padroeiro',
      ]);
    });
  });

  group('DadosFeriado', () {
    test('valida nome e dia/mês como o banco', () {
      DadosFeriado anual(int dia, int mes) => DadosFeriado.anual(
        nome: 'Feriado',
        abrangencia: AbrangenciaFeriado.estadual,
        dia: dia,
        mes: mes,
      );
      expect(anual(9, 7).validar(), isNull);
      expect(anual(29, 2).validar(), isNull);
      expect(anual(30, 2).validar(), 'Data inválida.');
      expect(anual(31, 4).validar(), 'Data inválida.');
      expect(anual(1, 13).validar(), 'Data inválida.');
      expect(
        DadosFeriado.unico(
          nome: ' X ',
          abrangencia: AbrangenciaFeriado.pessoal,
          data: DateTime(2026, 1, 2),
        ).validar(),
        contains('2 e 80'),
      );
    });

    test('mapa do banco: data única sem hora; anual sem data', () {
      final unico = DadosFeriado.unico(
        nome: 'Recesso',
        abrangencia: AbrangenciaFeriado.pessoal,
        data: DateTime(2026, 12, 24, 15, 30),
      ).paraMapa();
      expect(unico, {
        'nome': 'Recesso',
        'abrangencia': 'pessoal',
        'data': '2026-12-24',
        'dia': null,
        'mes': null,
      });
      final anual = DadosFeriado.anual(
        nome: 'Revolução Constitucionalista',
        abrangencia: AbrangenciaFeriado.estadual,
        dia: 9,
        mes: 7,
      ).paraMapa();
      expect(anual['data'], isNull);
      expect(anual['abrangencia'], 'estadual');
    });
  });
}
