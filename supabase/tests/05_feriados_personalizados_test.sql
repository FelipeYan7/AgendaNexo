-- Feriados personalizados: isolamento entre psicólogos e validações no banco.
-- Dados fictícios.
begin;
select plan(19);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('ffffffff-0000-0000-0000-000000000006', 'psicologa.f@exemplo.test', '{"nome":"Psicóloga F"}', 'authenticated', 'authenticated'),
  ('99999999-0000-0000-0000-000000000009', 'psicologo.g@exemplo.test', '{"nome":"Psicólogo G"}', 'authenticated', 'authenticated');

select ok((select relrowsecurity from pg_class where oid = 'public.feriados_personalizados'::regclass),
          'RLS habilitada');

-- ---------------------------------------------------------------- como F
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"ffffffff-0000-0000-0000-000000000006","role":"authenticated"}', true);

select lives_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes)
     values ('Revolução Constitucionalista', 'estadual', 9, 7) $$,
  'F cadastra feriado anual');
select lives_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, data)
     values ('Folga ponte', 'pessoal', '2026-12-24') $$,
  'F cadastra feriado em data única');
select lives_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes)
     values ('Dia raro', 'pessoal', 29, 2) $$,
  '29/02 anual é aceito');

select is((select count(*)::int from public.feriados_personalizados), 3, 'F vê os próprios feriados');
select is((select distinct psicologo_id from public.feriados_personalizados),
          'ffffffff-0000-0000-0000-000000000006'::uuid, 'psicologo_id vem de auth.uid()');

select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, data, dia, mes)
     values ('Ambos', 'pessoal', '2026-01-02', 2, 1) $$,
  '23514', null, 'não pode ser anual e de data única ao mesmo tempo');
select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia) values ('Nenhum', 'pessoal') $$,
  '23514', null, 'precisa de data ou de dia/mês');
select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes) values ('Inválido', 'pessoal', 30, 2) $$,
  '23514', null, '30/02 é recusado');
select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes) values ('Inválido', 'pessoal', 31, 4) $$,
  '23514', null, '31/04 é recusado');
select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes) values ('X', 'pessoal', 1, 1) $$,
  '23514', null, 'nome curto demais é recusado');
select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes) values ('Repetido', 'municipal', 9, 7) $$,
  '23505', null, 'mesmo dia/mês anual não duplica');
select throws_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, data) values ('Repetido', 'pessoal', '2026-12-24') $$,
  '23505', null, 'mesma data única não duplica');
select throws_ok(
  $$ insert into public.feriados_personalizados (psicologo_id, nome, abrangencia, dia, mes)
     values ('99999999-0000-0000-0000-000000000009', 'Intruso', 'pessoal', 1, 3) $$,
  '42501', null, 'cliente não define psicologo_id');

-- ---------------------------------------------------------------- como G
select set_config('request.jwt.claims', '{"sub":"99999999-0000-0000-0000-000000000009","role":"authenticated"}', true);

select is_empty('select * from public.feriados_personalizados', 'G não vê feriados de F');
select is_empty($$ update public.feriados_personalizados set nome = 'Alterado' returning id $$,
                'G não altera feriados de F');
select is_empty($$ delete from public.feriados_personalizados returning id $$,
                'G não exclui feriados de F');
select lives_ok(
  $$ insert into public.feriados_personalizados (nome, abrangencia, dia, mes)
     values ('Revolução Constitucionalista', 'estadual', 9, 7) $$,
  'G pode cadastrar o mesmo dia que F (unicidade é por psicólogo)');

-- ---------------------------------------------------------------- anon
reset role;
set local role anon;
select throws_ok('select * from public.feriados_personalizados', '42501', null, 'anon não lê feriados');

select * from finish();
rollback;
