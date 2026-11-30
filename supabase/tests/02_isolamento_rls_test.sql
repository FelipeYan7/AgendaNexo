-- Isolamento entre psicólogos: B não pode ver, alterar, excluir nem
-- referenciar dados de A. Dados 100% fictícios.
begin;
select plan(20);

-- Usuários fictícios (o trigger cria os perfis).
insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'psicologa.a@exemplo.test', '{"nome":"Psicóloga A"}', 'authenticated', 'authenticated'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'psicologo.b@exemplo.test', '{"nome":"Psicólogo B"}', 'authenticated', 'authenticated');

select is((select count(*)::int from public.perfis
            where id in ('aaaaaaaa-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000002')),
          2, 'trigger criou os dois perfis');

-- ---------------------------------------------------------------- como A
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"aaaaaaaa-0000-0000-0000-000000000001","role":"authenticated"}', true);

select lives_ok(
  $$ insert into public.pacientes (id, nome, telefone) values
       ('11111111-0000-0000-0000-00000000000a', 'Paciente Fictício A', '11988887777') $$,
  'A cadastra paciente');

select lives_ok(
  $$ insert into public.agendamentos (id, paciente_id, inicio, fim) values
       ('22222222-0000-0000-0000-00000000000a', '11111111-0000-0000-0000-00000000000a',
        now() + interval '1 day', now() + interval '1 day 50 minutes') $$,
  'A cria agendamento');

select is((select psicologo_id from public.pacientes),
          'aaaaaaaa-0000-0000-0000-000000000001'::uuid, 'psicologo_id vem de auth.uid()');

select throws_ok(
  $$ insert into public.pacientes (psicologo_id, nome, telefone)
     values ('bbbbbbbb-0000-0000-0000-000000000002', 'Intruso', '11900000000') $$,
  '42501', null, 'cliente não pode definir psicologo_id');

select is((select count(*)::int from public.perfis), 1, 'A vê apenas o próprio perfil');

-- ---------------------------------------------------------------- como B
select set_config('request.jwt.claims', '{"sub":"bbbbbbbb-0000-0000-0000-000000000002","role":"authenticated"}', true);

select is_empty('select * from public.pacientes',    'B não vê pacientes de A');
select is_empty('select * from public.agendamentos', 'B não vê agendamentos de A');
select is((select nome from public.perfis), 'Psicólogo B', 'B vê só o próprio perfil');

select is_empty(
  $$ update public.pacientes set nome = 'Alterado por B' returning id $$,
  'B não altera pacientes de A');
select is_empty(
  $$ update public.agendamentos set status = 'cancelado' returning id $$,
  'B não altera agendamentos de A');
select is_empty(
  $$ delete from public.agendamentos returning id $$,
  'B não exclui agendamentos de A');
select is_empty(
  $$ delete from public.pacientes returning id $$,
  'B não exclui pacientes de A');
select is_empty(
  $$ update public.perfis set nome = 'Hackeado' where id = 'aaaaaaaa-0000-0000-0000-000000000001' returning id $$,
  'B não altera perfil de A');

select throws_ok(
  $$ insert into public.agendamentos (paciente_id, inicio, fim) values
       ('11111111-0000-0000-0000-00000000000a', now() + interval '2 days', now() + interval '2 days 1 hour') $$,
  '23503', null, 'B não agenda usando paciente de A');

select throws_ok(
  $$ insert into public.integracoes_google (psicologo_id, ativo)
     values ('aaaaaaaa-0000-0000-0000-000000000001', true) $$,
  '42501', null, 'B não cria integração em nome de A');

select throws_ok(
  $$ update public.agendamentos set versao = 99 $$,
  '42501', null, 'cliente não altera a versão diretamente');

-- ------------------------------------------------- confere como superusuário
reset role;

select is((select nome from public.pacientes where id = '11111111-0000-0000-0000-00000000000a'),
          'Paciente Fictício A', 'paciente de A permanece intacto');
select is((select status::text from public.agendamentos where id = '22222222-0000-0000-0000-00000000000a'),
          'agendado', 'agendamento de A permanece intacto');
select is((select nome from public.perfis where id = 'aaaaaaaa-0000-0000-0000-000000000001'),
          'Psicóloga A', 'perfil de A permanece intacto');

select * from finish();
rollback;
