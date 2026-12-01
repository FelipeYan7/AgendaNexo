import 'package:agenda_nexo/dominio/modelos/bloqueio_agenda.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ferias = BloqueioAgenda(
    id: 'b1',
    inicio: DateTime(2026, 12, 21),
    fim: DateTime(2027, 1, 4),
    motivo: 'Férias',
  );
  final congresso = BloqueioAgenda(
    id: 'b2',
    inicio: DateTime(2026, 12, 8, 8),
    fim: DateTime(2026, 12, 8, 12),
  );
  final viagem = BloqueioAgenda(
    id: 'b3',
    inicio: DateTime(2026, 12, 9, 14),
    fim: DateTime(2026, 12, 10, 10),
  );

  test('dia inteiro e último dia (fim exclusivo)', () {
    expect(ferias.diaInteiro, isTrue);
    expect(ferias.ultimoDia, DateTime(2027, 1, 3));
    expect(congresso.diaInteiro, isFalse);
    expect(congresso.ultimoDia, DateTime(2026, 12, 8));
  });

  test('sobreposição com fim exclusivo', () {
    expect(
      congresso.sobrepoe(DateTime(2026, 12, 8, 11), DateTime(2026, 12, 8, 13)),
      isTrue,
    );
    expect(
      congresso.sobrepoe(DateTime(2026, 12, 8, 12), DateTime(2026, 12, 8, 13)),
      isFalse,
    );
    expect(
      congresso.sobrepoe(DateTime(2026, 12, 8, 7), DateTime(2026, 12, 8, 8)),
      isFalse,
    );
  });

  test('trecho em cada dia de um bloqueio que atravessa a meia-noite', () {
    expect(viagem.trechoNoDia(DateTime(2026, 12, 8)), isNull);
    expect(viagem.trechoNoDia(DateTime(2026, 12, 9)), (
      inicio: DateTime(2026, 12, 9, 14),
      fim: DateTime(2026, 12, 10),
    ));
    expect(viagem.trechoNoDia(DateTime(2026, 12, 10)), (
      inicio: DateTime(2026, 12, 10),
      fim: DateTime(2026, 12, 10, 10),
    ));
    expect(viagem.cobreDiaInteiro(DateTime(2026, 12, 9)), isFalse);
    expect(ferias.cobreDiaInteiro(DateTime(2026, 12, 25)), isTrue);
    expect(ferias.cobreDiaInteiro(DateTime(2027, 1, 4)), isFalse);
  });

  test('dados: dias inteiros incluem o último dia', () {
    final d = DadosBloqueio.diasInteiros(
      primeiro: DateTime(2026, 12, 21, 15),
      ultimo: DateTime(2027, 1, 3),
      motivo: '  Férias  ',
    );
    expect(d.inicio, DateTime(2026, 12, 21));
    expect(d.fim, DateTime(2027, 1, 4));
    expect(d.motivo, 'Férias');
    expect(d.validar(), isNull);
  });

  test('dados: validação igual à do banco', () {
    final base = DateTime(2026, 12, 8, 8);
    expect(
      DadosBloqueio(inicio: base, fim: base).validar(),
      'O fim precisa ser depois do início.',
    );
    expect(
      DadosBloqueio(
        inicio: base,
        fim: base.add(const Duration(days: 367)),
      ).validar(),
      'Um bloqueio pode ter no máximo 366 dias.',
    );
    expect(
      DadosBloqueio(
        inicio: base,
        fim: base.add(const Duration(hours: 1)),
        motivo: 'a' * 81,
      ).validar(),
      contains('80 caracteres'),
    );
    expect(
      DadosBloqueio(
        inicio: base,
        fim: base.add(const Duration(hours: 1)),
        motivo: '   ',
      ).motivo,
      isNull,
    );
  });

  test('dados: envia horários em UTC e lê de volta no horário local', () {
    final d = DadosBloqueio(
      inicio: DateTime(2026, 12, 8, 8),
      fim: DateTime(2026, 12, 8, 12),
    );
    final mapa = d.paraMapa();
    expect(mapa['inicio'], endsWith('Z'));
    expect(mapa['motivo'], isNull);
    final lido = BloqueioAgenda.deMapa({'id': 'x', ...mapa});
    expect(lido.inicio, DateTime(2026, 12, 8, 8));
    expect(lido.fim, DateTime(2026, 12, 8, 12));
  });
}
