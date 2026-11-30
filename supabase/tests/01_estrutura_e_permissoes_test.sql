-- Estrutura de segurança: RLS habilitada e nenhum acesso para "anon".
begin;
select plan(12);

select ok(relrowsecurity, format('RLS habilitada em %s', relname))
  from pg_class
 where oid in ('public.perfis'::regclass, 'public.pacientes'::regclass,
               'public.agendamentos'::regclass, 'public.integracoes_google'::regclass)
 order by relname;

-- Toda tabela do schema public precisa ter RLS (pega tabelas criadas no futuro).
select is_empty(
  $$ select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
      where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity $$,
  'nenhuma tabela pública sem RLS'
);

-- Toda policy é restrita a "authenticated" (nenhuma vale para anon/public).
select is_empty(
  $$ select policyname from pg_policies
      where schemaname = 'public' and roles <> '{authenticated}' $$,
  'todas as policies são "to authenticated"'
);

set local role anon;

select throws_ok('select * from public.perfis',             '42501', null, 'anon não lê perfis');
select throws_ok('select * from public.pacientes',          '42501', null, 'anon não lê pacientes');
select throws_ok('select * from public.agendamentos',       '42501', null, 'anon não lê agendamentos');
select throws_ok('select * from public.integracoes_google', '42501', null, 'anon não lê integrações');
select throws_ok($$ insert into public.pacientes (nome, telefone) values ('Teste', '11999990000') $$,
                 '42501', null, 'anon não insere pacientes');

reset role;

-- Nenhuma tabela guarda tokens/segredos do Google.
select is_empty(
  $$ select column_name from information_schema.columns
      where table_schema = 'public' and column_name ~* '(token|secret|senha|password)' $$,
  'nenhuma coluna de token/segredo no schema public'
);

select * from finish();
rollback;
