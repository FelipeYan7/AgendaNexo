-- Regras de negócio garantidas pelo banco (RN01–RN03) e controle de sincronização.
begin;
select plan(20);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('cccccccc-0000-0000-0000-000000000003', 'psicologa.c@exemplo.test', '{"nome":"Psicóloga C"}', 'authenticated', 'authenticated');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"cccccccc-0000-0000-0000-000000000003","role":"authenticated"}', true);

insert into public.pacientes (id, nome, telefone, email) values
  ('33333333-0000-0000-0000-00000000000c', 'Paciente Fictício C', '1133334444', 'paciente.c@exemplo.test');

-- ---------------------------------------------------------------- RN01
select throws_ok($$ insert into public.pacientes (nome, telefone) values ('X', '11999990000') $$,
                 '23514', null, 'RN01: nome muito curto é rejeitado');
select throws_ok($$ insert into public.pacientes (nome, telefone) values ('Fulano', '1199') $$,
                 '23514', null, 'RN01: telefone inválido é rejeitado');
select throws_ok($$ insert into public.pacientes (nome, telefone, email) values ('Fulano', '11999990000', 'sem-arroba') $$,
                 '23514', null, 'RN01: e-mail inválido é rejeitado');
select throws_ok($$ insert into public.pacientes (nome, telefone, email)
                    values ('Fulano', '11999990000', repeat('a', 250) || '@exemplo.test') $$,
                 '23514', null, 'RN01: e-mail com mais de 254 caracteres é rejeitado');
select lives_ok($$ insert into public.pacientes (nome, telefone) values ('Sem Email', '11999990000') $$,
                'RN01: e-mail é opcional');
select throws_ok($$ insert into public.agendamentos (paciente_id, inicio, fim)
                    values ('33333333-0000-0000-0000-00000000000c', null, now() + interval '1 day') $$,
                 '23502', null, 'RN01: início obrigatório');

-- ---------------------------------------------------------------- RN02
select throws_ok($$ insert into public.agendamentos (paciente_id, inicio, fim)
                    values ('33333333-0000-0000-0000-00000000000c', now() - interval '1 hour', now()) $$,
                 '23514', 'Não é permitido agendar em data/hora passada.', 'RN02: não agenda no passado');

insert into public.agendamentos (id, paciente_id, inicio, fim) values
  ('44444444-0000-0000-0000-00000000000c', '33333333-0000-0000-0000-00000000000c',
   date_trunc('hour', now()) + interval '3 days 10 hours', date_trunc('hour', now()) + interval '3 days 11 hours');

select throws_ok($$ update public.agendamentos set inicio = now() - interval '1 day', fim = now()
                     where id = '44444444-0000-0000-0000-00000000000c' $$,
                 '23514', null, 'RN02: não reagenda para o passado');

select throws_ok($$ insert into public.agendamentos (paciente_id, inicio, fim)
                    values ('33333333-0000-0000-0000-00000000000c', now() + interval '2 hours', now() + interval '1 hour') $$,
                 '23514', null, 'fim precisa ser após o início');

-- ---------------------------------------------------------------- RN03
select throws_ok($$ insert into public.agendamentos (paciente_id, inicio, fim) values
                    ('33333333-0000-0000-0000-00000000000c',
                     date_trunc('hour', now()) + interval '3 days 10 hours 30 minutes',
                     date_trunc('hour', now()) + interval '3 days 11 hours 30 minutes') $$,
                 '23P01', null, 'RN03: horário sobreposto é rejeitado');

select lives_ok($$ insert into public.agendamentos (paciente_id, inicio, fim) values
                   ('33333333-0000-0000-0000-00000000000c',
                    date_trunc('hour', now()) + interval '3 days 11 hours',
                    date_trunc('hour', now()) + interval '3 days 12 hours') $$,
                'RN03: horários encostados (sem sobreposição) são aceitos');

update public.agendamentos set status = 'cancelado' where id = '44444444-0000-0000-0000-00000000000c';
select lives_ok($$ insert into public.agendamentos (paciente_id, inicio, fim) values
                   ('33333333-0000-0000-0000-00000000000c',
                    date_trunc('hour', now()) + interval '3 days 10 hours',
                    date_trunc('hour', now()) + interval '3 days 11 hours') $$,
                'RN03: horário de agendamento cancelado fica livre');

-- ------------------------------------------------------ sincronização
select is((select google_event_id from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
          '4444444400000000000000000000000c', 'google_event_id = UUID sem hífens');
select matches((select google_event_id from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
               '^[0-9a-v]{5,255}$', 'google_event_id é base32hex válido para a API do Google');
select is((select versao from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
          2, 'mudança de status incrementa a versão');
select is((select sinc_status::text from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
          'desativada', 'sem Google conectado, sincronização fica desativada');

insert into public.integracoes_google (calendario_id, ativo) values ('calendario-ficticio', true);
update public.agendamentos set inicio = inicio + interval '1 day', fim = fim + interval '1 day'
 where id = '44444444-0000-0000-0000-00000000000c';
select is((select sinc_status::text from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
          'pendente', 'com Google ativo, reagendamento fica pendente de sincronização');

-- Cliente tenta marcar como sincronizada uma versão antiga: o banco recusa.
update public.agendamentos set sinc_status = 'sincronizado', sinc_versao = 2
 where id = '44444444-0000-0000-0000-00000000000c';
select is((select sinc_status::text from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
          'pendente', 'versão antiga não pode ser marcada como sincronizada');

update public.agendamentos set sinc_status = 'sincronizado', sinc_versao = 3, sinc_em = now()
 where id = '44444444-0000-0000-0000-00000000000c';
select is((select sinc_status::text from public.agendamentos where id = '44444444-0000-0000-0000-00000000000c'),
          'sincronizado', 'versão atual é marcada como sincronizada');

-- Paciente com agendamentos não pode ser apagado sem antes tratar os agendamentos.
select throws_ok($$ delete from public.pacientes where id = '33333333-0000-0000-0000-00000000000c' $$,
                 '23503', null, 'paciente com agendamentos não é excluído em cascata');

select * from finish();
rollback;
