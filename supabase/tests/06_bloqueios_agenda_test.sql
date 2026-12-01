-- Bloqueios da agenda: regras no banco (atendimento não entra em período
-- bloqueado), preservação dos atendimentos existentes e isolamento entre
-- psicólogos. Dados fictícios.
begin;
select plan(27);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('abababab-0000-0000-0000-00000000000a', 'psicologa.h@exemplo.test', '{"nome":"Psicóloga H"}', 'authenticated', 'authenticated'),
  ('cdcdcdcd-0000-0000-0000-00000000000c', 'psicologo.i@exemplo.test', '{"nome":"Psicólogo I"}', 'authenticated', 'authenticated');

-- Dia de referência: daqui a 10 dias, à meia-noite (horário do servidor).
create temporary table ref as select date_trunc('day', now()) + interval '10 days' as d;
grant select on ref to authenticated;

select ok((select relrowsecurity from pg_class where oid = 'public.bloqueios_agenda'::regclass),
          'RLS habilitada');
select ok(not has_function_privilege('authenticated', 'public.validar_agendamento_fora_de_bloqueio()', 'execute'),
          'cliente não executa a função do trigger');

-- ---------------------------------------------------------------- como H
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"abababab-0000-0000-0000-00000000000a","role":"authenticated"}', true);

insert into public.pacientes (id, nome, telefone) values
  ('abababab-1111-0000-0000-00000000000a', 'Paciente Fictício H', '1133334444');

-- Atendimento marcado ANTES de existir o bloqueio.
insert into public.agendamentos (id, paciente_id, inicio, fim) values
  ('abababab-2222-0000-0000-000000000001', 'abababab-1111-0000-0000-00000000000a',
   (select d from ref) + interval '9 hours', (select d from ref) + interval '9 hours 50 minutes');

select lives_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim, motivo) values
     ((select d from ref) + interval '8 hours', (select d from ref) + interval '12 hours', 'Congresso') $$,
  'cria bloqueio mesmo com atendimento no período');
select is((select status::text from public.agendamentos where id = 'abababab-2222-0000-0000-000000000001'),
          'agendado', 'atendimento existente não é cancelado automaticamente');
select is((select psicologo_id from public.bloqueios_agenda),
          'abababab-0000-0000-0000-00000000000a'::uuid, 'psicologo_id vem de auth.uid()');

select throws_ok(
  $$ insert into public.agendamentos (paciente_id, inicio, fim) values
     ('abababab-1111-0000-0000-00000000000a',
      (select d from ref) + interval '10 hours', (select d from ref) + interval '10 hours 50 minutes') $$,
  '23514', 'Horário bloqueado na agenda.', 'não cria atendimento dentro do bloqueio');
select throws_ok(
  $$ insert into public.agendamentos (paciente_id, inicio, fim) values
     ('abababab-1111-0000-0000-00000000000a',
      (select d from ref) + interval '11 hours 30 minutes', (select d from ref) + interval '12 hours 20 minutes') $$,
  '23514', 'Horário bloqueado na agenda.', 'não cria atendimento que invade o fim do bloqueio');

insert into public.agendamentos (id, paciente_id, inicio, fim) values
  ('abababab-2222-0000-0000-000000000002', 'abababab-1111-0000-0000-00000000000a',
   (select d from ref) + interval '12 hours', (select d from ref) + interval '12 hours 50 minutes');
select is((select count(*)::int from public.agendamentos where id = 'abababab-2222-0000-0000-000000000002'),
          1, 'atendimento logo após o fim do bloqueio é aceito');

select throws_ok(
  $$ update public.agendamentos set inicio = (select d from ref) + interval '11 hours',
                                    fim = (select d from ref) + interval '11 hours 50 minutes'
      where id = 'abababab-2222-0000-0000-000000000002' $$,
  '23514', 'Horário bloqueado na agenda.', 'não move atendimento para dentro do bloqueio');

select lives_ok(
  $$ update public.agendamentos set status = 'cancelado' where id = 'abababab-2222-0000-0000-000000000001' $$,
  'muda só a situação de atendimento que já estava no período');
select throws_ok(
  $$ update public.agendamentos set status = 'agendado' where id = 'abababab-2222-0000-0000-000000000001' $$,
  '23514', 'Horário bloqueado na agenda.', 'não reativa atendimento dentro do bloqueio');

select throws_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim) values
     ((select d from ref) + interval '11 hours', (select d from ref) + interval '14 hours') $$,
  '23P01', null, 'bloqueios do mesmo psicólogo não se sobrepõem');
select lives_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim) values
     ((select d from ref) + interval '1 day', (select d from ref) + interval '3 days') $$,
  'bloqueio de dias inteiros sem motivo');
select throws_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim) values
     ((select d from ref) + interval '5 days', (select d from ref) + interval '5 days') $$,
  '23514', null, 'fim precisa ser após o início');
select throws_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim) values
     ((select d from ref) + interval '10 days', (select d from ref) + interval '400 days') $$,
  '23514', null, 'duração máxima de 366 dias');
select throws_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim, motivo) values
     ((select d from ref) + interval '6 days', (select d from ref) + interval '7 days', '   ') $$,
  '23514', null, 'motivo em branco é recusado');
select throws_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim, motivo) values
     ((select d from ref) + interval '6 days', (select d from ref) + interval '7 days', repeat('a', 81)) $$,
  '23514', null, 'motivo com mais de 80 caracteres é recusado');
select throws_ok(
  $$ insert into public.bloqueios_agenda (psicologo_id, inicio, fim) values
     ('cdcdcdcd-0000-0000-0000-00000000000c', (select d from ref) + interval '6 days', (select d from ref) + interval '7 days') $$,
  '42501', null, 'cliente não define psicologo_id');

select lives_ok(
  $$ update public.bloqueios_agenda set motivo = 'Congresso regional'
      where motivo like 'Congresso%' $$,
  'edita o motivo do bloqueio');
select lives_ok(
  $$ delete from public.bloqueios_agenda where motivo like 'Congresso%' $$,
  'exclui o bloqueio');
select lives_ok(
  $$ update public.agendamentos set status = 'agendado' where id = 'abababab-2222-0000-0000-000000000001' $$,
  'sem o bloqueio, o atendimento pode ser reativado');

-- ---------------------------------------------------------------- como I
select set_config('request.jwt.claims', '{"sub":"cdcdcdcd-0000-0000-0000-00000000000c","role":"authenticated"}', true);

select is_empty('select * from public.bloqueios_agenda', 'I não vê bloqueios de H');
select is_empty($$ update public.bloqueios_agenda set motivo = 'Alterado' returning id $$,
                'I não altera bloqueios de H');
select is_empty($$ delete from public.bloqueios_agenda returning id $$,
                'I não exclui bloqueios de H');

insert into public.pacientes (id, nome, telefone) values
  ('cdcdcdcd-1111-0000-0000-00000000000c', 'Paciente Fictício I', '1144445555');
select lives_ok(
  $$ insert into public.agendamentos (paciente_id, inicio, fim) values
     ('cdcdcdcd-1111-0000-0000-00000000000c',
      (select d from ref) + interval '1 day 10 hours', (select d from ref) + interval '1 day 11 hours') $$,
  'bloqueio de H não afeta a agenda de I');
select lives_ok(
  $$ insert into public.bloqueios_agenda (inicio, fim) values
     ((select d from ref) + interval '1 day', (select d from ref) + interval '2 days') $$,
  'I pode bloquear o mesmo período que H');

-- ---------------------------------------------------------------- anon
reset role;
set local role anon;
select throws_ok('select * from public.bloqueios_agenda', '42501', null, 'anon não lê bloqueios');

select * from finish();
rollback;
