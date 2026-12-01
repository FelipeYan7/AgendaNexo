import 'package:agenda_nexo/apresentacao/configuracoes/controladores/controlador_feriados.dart';
import 'package:agenda_nexo/dominio/modelos/feriado_personalizado.dart';
import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:flutter_test/flutter_test.dart';

import '../falsos/repositorio_feriados_falso.dart';

void main() {
  late RepositorioFeriadosFalso repositorio;
  late ControladorFeriados controlador;

  final aniversario = DadosFeriado.anual(
    nome: 'Aniversário da cidade',
    abrangencia: AbrangenciaFeriado.municipal,
    dia: 4,
    mes: 12,
  );

  setUp(() {
    repositorio = RepositorioFeriadosFalso();
    controlador = ControladorFeriados(
      repositorio,
      agora: () => DateTime(2026, 11, 30),
    );
  });

  test('carrega e mostra os nacionais do ano atual', () async {
    await controlador.carregar();
    expect(controlador.carregou, isTrue);
    expect(controlador.personalizados, isEmpty);
    expect(controlador.ano, 2026);
    expect(controlador.nacionaisDoAno.first.nome, 'Confraternização Universal');

    controlador.mudarAno(1);
    expect(controlador.ano, 2027);
    expect(
      controlador.nacionaisDoAno.firstWhere((f) => f.nome == 'Carnaval').data,
      DateTime(2027, 2, 8),
    );
  });

  test('erro de carga fica disponível para "tentar novamente"', () async {
    repositorio.proximoErro = const ErroAplicativo(
      TipoErro.semConexao,
      'Sem conexão.',
    );
    await controlador.carregar();
    expect(controlador.carregou, isFalse);
    expect(controlador.erroCarga?.tipo, TipoErro.semConexao);

    await controlador.carregar();
    expect(controlador.carregou, isTrue);
    expect(controlador.erroCarga, isNull);
  });

  test('cria, edita e exclui recarregando a lista', () async {
    await controlador.carregar();
    expect(
      await controlador.salvar(aniversario),
      isA<Sucesso<FeriadoPersonalizado>>(),
    );
    final criado = controlador.personalizados.single;
    expect(criado.nome, 'Aniversário da cidade');

    final editado = DadosFeriado.anual(
      nome: 'Padroeira',
      abrangencia: AbrangenciaFeriado.municipal,
      dia: 8,
      mes: 12,
    );
    expect(
      await controlador.salvar(editado, id: criado.id),
      isA<Sucesso<FeriadoPersonalizado>>(),
    );
    expect(controlador.personalizados.single.nome, 'Padroeira');

    expect(await controlador.excluir(criado), isA<Sucesso<void>>());
    expect(controlador.personalizados, isEmpty);
    expect(repositorio.chamadas, [
      'listar',
      'criar:Aniversário da cidade',
      'listar',
      'atualizar:${criado.id}:Padroeira',
      'listar',
      'excluir:${criado.id}',
      'listar',
    ]);
  });

  test('valida no app antes de enviar', () async {
    final r = await controlador.salvar(
      DadosFeriado.anual(
        nome: ' ',
        abrangencia: AbrangenciaFeriado.pessoal,
        dia: 1,
        mes: 1,
      ),
    );
    expect(r, isA<Falha<FeriadoPersonalizado>>());
    expect(controlador.erro?.tipo, TipoErro.dadosInvalidos);
    expect(repositorio.chamadas, isEmpty);
  });

  test('dia repetido é recusado com mensagem clara', () async {
    await controlador.salvar(aniversario);
    final r = await controlador.salvar(aniversario);
    expect(r, isA<Falha<FeriadoPersonalizado>>());
    expect(
      controlador.erro?.mensagem,
      'Já existe um feriado cadastrado nesse dia.',
    );
    expect(controlador.personalizados, hasLength(1));
  });
}
