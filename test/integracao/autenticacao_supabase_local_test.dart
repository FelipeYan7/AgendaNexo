/// Teste de integração REAL do [RepositorioAutenticacaoSupabase] contra o Supabase
/// LOCAL (Docker), lendo os códigos enviados por e-mail no Mailpit.
/// Ver variáveis necessárias em `apoio_supabase_local.dart`.
@TestOn('vm')
library;

import 'package:agenda_nexo/nucleo/resultado.dart';
import 'package:agenda_nexo/dados/repositorios/repositorio_autenticacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'apoio_supabase_local.dart';

void main() {
  final local = SupabaseLocal.config;
  Future<String> lerCodigo(String email, String assunto) =>
      local!.lerCodigo(email, assunto);

  group(
    'RepositorioAutenticacaoSupabase (Supabase local)',
    skip: local == null,
    () {
      late SupabaseClient cliente;
      late RepositorioAutenticacaoSupabase repositorio;
      final email =
          'teste.${DateTime.now().microsecondsSinceEpoch}@exemplo.test';
      const senha = 'senhaTeste1';
      const novaSenha = 'novaSenha2';

      setUpAll(() {
        cliente = local!.novoCliente();
        repositorio = RepositorioAutenticacaoSupabase(cliente.auth);
      });

      tearDownAll(() => cliente.dispose());

      test('cadastro exige confirmação de e-mail', () async {
        final r = await repositorio.cadastrar(
          nome: 'Ana Fictícia',
          email: email,
          senha: senha,
        );
        expect(r, isA<Sucesso<void>>());
        expect(repositorio.autenticado, isFalse);

        final login = await repositorio.entrar(email: email, senha: senha);
        expect((login as Falha).erro.tipo, TipoErro.emailNaoConfirmado);
      });

      test('código errado é recusado', () async {
        final r = await repositorio.confirmarEmail(
          email: email,
          codigo: '000000',
        );
        expect((r as Falha).erro.tipo, TipoErro.codigoInvalido);
        expect(repositorio.autenticado, isFalse);
      });

      test('código do e-mail confirma e autentica; perfil é criado', () async {
        final codigo = await lerCodigo(email, 'confirmação');
        final r = await repositorio.confirmarEmail(
          email: email,
          codigo: codigo,
        );
        expect(r, isA<Sucesso<void>>());
        expect(repositorio.autenticado, isTrue);
        expect(repositorio.nomeUsuario, 'Ana Fictícia');

        final perfis = await cliente.from('perfis').select('nome');
        expect(perfis, [
          {'nome': 'Ana Fictícia'},
        ]);
      });

      test('senha errada é recusada; correta autentica', () async {
        await repositorio.sair();
        expect(repositorio.autenticado, isFalse);

        final errada = await repositorio.entrar(
          email: email,
          senha: 'errada123',
        );
        expect((errada as Falha).erro.tipo, TipoErro.credenciaisInvalidas);

        final certa = await repositorio.entrar(
          email: email.toUpperCase(),
          senha: senha,
        );
        expect(certa, isA<Sucesso<void>>(), reason: 'e-mail é normalizado');
      });

      test('recuperação de senha por código', () async {
        await repositorio.sair();
        expect(
          await repositorio.solicitarRecuperacaoSenha(email),
          isA<Sucesso<void>>(),
        );

        final codigo = await lerCodigo(email, 'redefinir');
        final verificado = await repositorio.verificarCodigoRecuperacao(
          email: email,
          codigo: codigo,
        );
        expect(verificado, isA<Sucesso<void>>());
        expect(repositorio.aguardandoNovaSenha, isTrue);

        expect(
          await repositorio.definirNovaSenha(novaSenha),
          isA<Sucesso<void>>(),
        );
        expect(repositorio.aguardandoNovaSenha, isFalse);

        await repositorio.sair();
        final antiga = await repositorio.entrar(email: email, senha: senha);
        expect((antiga as Falha).erro.tipo, TipoErro.credenciaisInvalidas);
        expect(
          await repositorio.entrar(email: email, senha: novaSenha),
          isA<Sucesso<void>>(),
        );
      });

      test('RLS: usuário autenticado só vê o próprio perfil', () async {
        final perfis = await cliente.from('perfis').select('id');
        expect(perfis, hasLength(1));
        expect(perfis.single['id'], cliente.auth.currentUser!.id);
      });
    },
  );
}
