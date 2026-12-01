-- Indicadores da agenda: agregação correta, fuso, nenhum dado pessoal no
-- resultado e isolamento entre psicólogos. Dados fictícios.
begin;
select plan(18);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('e1e1e1e1-0000-0000-0000-00000000000e', 'psicologa.j@exemplo.test', '{"nome":"Psicóloga J"}', 'authenticated', 'authenticated'),
  ('f2f2f2f2-0000-0000-0000-00000000000f', 'psicologo.k@exemplo.test', '{"nome":"Psicólogo K"}', 'authenticated', 'authenticated');

-- Dia de referência (data local de São Paulo) daqui a 10 dias.
create temporary table ref as
  select ((now() at time zone 'America/Sao_Paulo')::date + 10) as d;
grant select on ref to authenticated;

select ok(not (select prosecdef from pg_proc where proname = 'indicadores_agenda'),
          'função é SECURITY INVOKER');
select ok(not has_function_privilege('anon', 'public.indicadores_agenda(date, date)', 'execute'),
          'anon não executa');
select ok(has_function_privilege('authenticated', 'public.indicadores_agenda(date, date)', 'execute'),
          'authenticated executa');

-- ---------------------------------------------------------------- como J
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"e1e1e1e1-0000-0000-0000-00000000000e","role":"authenticated"}', true);

insert into public.pacientes (id, nome, telefone, email) values
  ('e1e1e1e1-1111-0000-0000-000000000001', 'Paciente Sigiloso Um', '1133330001', 'sigiloso.um@exemplo.test'),
  ('e1e1e1e1-1111-0000-0000-000000000002', 'Paciente Sigiloso Dois', '1133330002', null);

-- Horários em São Paulo, convertidos para timestamptz.
create function pg_temp.sp(dia date, hora interval) returns timestamptz
  language sql immutable as $$ select (dia + hora)::timestamp at time zone 'America/Sao_Paulo' $$;

insert into public.agendamentos (id, paciente_id, inicio, fim) values
  ('e1e1e1e1-2222-0000-0000-000000000001', 'e1e1e1e1-1111-0000-0000-000000000001',
   pg_temp.sp((select d from ref), '09:00'), pg_temp.sp((select d from ref), '09:50')),
  ('e1e1e1e1-2222-0000-0000-000000000002', 'e1e1e1e1-1111-0000-0000-000000000002',
   pg_temp.sp((select d from ref), '10:00'), pg_temp.sp((select d from ref), '11:00')),
  ('e1e1e1e1-2222-0000-0000-000000000003', 'e1e1e1e1-1111-0000-0000-000000000001',
   pg_temp.sp((select d from ref), '11:00'), pg_temp.sp((select d from ref), '11:50')),
  ('e1e1e1e1-2222-0000-0000-000000000004', 'e1e1e1e1-1111-0000-0000-000000000002',
   pg_temp.sp((select d from ref), '14:00'), pg_temp.sp((select d from ref), '14:50')),
  -- 23:30 em São Paulo já é o dia seguinte em UTC: deve contar no dia d.
  ('e1e1e1e1-2222-0000-0000-000000000005', 'e1e1e1e1-1111-0000-0000-000000000001',
   pg_temp.sp((select d from ref), '23:00'), pg_temp.sp((select d from ref), '23:30')),
  ('e1e1e1e1-2222-0000-0000-000000000006', 'e1e1e1e1-1111-0000-0000-000000000002',
   pg_temp.sp((select d from ref) + 1, '09:00'), pg_temp.sp((select d from ref) + 1, '09:50'));

update public.agendamentos set status = 'realizado' where id = 'e1e1e1e1-2222-0000-0000-000000000001';
update public.agendamentos set status = 'falta'     where id = 'e1e1e1e1-2222-0000-0000-000000000002';
update public.agendamentos set status = 'cancelado' where id = 'e1e1e1e1-2222-0000-0000-000000000004';
-- Excluído (aguardando o Google): não entra nos indicadores.
update public.agendamentos set excluido_em = now() where id = 'e1e1e1e1-2222-0000-0000-000000000006';

create temporary table r as
  select public.indicadores_agenda((select d from ref), (select d from ref) + 1) as j;

select is((select j->>'fuso' from r), 'America/Sao_Paulo', 'sem configuração, usa o fuso padrão');
select is((select jsonb_array_length(j->'por_dia') from r), 4,
          'uma linha por dia e situação (agendado, realizado, cancelado, falta)');
select is((select (e->>'quantidade')::int from r, jsonb_array_elements(j->'por_dia') e
            where e->>'status' = 'agendado'), 2, 'dois agendados no dia (incluindo 23:00 local)');
select is((select (e->>'minutos')::int from r, jsonb_array_elements(j->'por_dia') e
            where e->>'status' = 'agendado'), 80, 'minutos dos agendados');
select is((select e->>'dia' from r, jsonb_array_elements(j->'por_dia') e
            where e->>'status' = 'agendado'), (select d from ref)::text,
          'o atendimento das 23:00 de São Paulo conta no dia local');
select is((select (e->>'minutos')::int from r, jsonb_array_elements(j->'por_dia') e
            where e->>'status' = 'falta'), 60, 'falta conta com os minutos');
select is((select sum((e->>'quantidade')::int)::int from r, jsonb_array_elements(j->'por_hora') e), 4,
          'por hora ignora os cancelados');
select is((select (e->>'quantidade')::int from r, jsonb_array_elements(j->'por_hora') e
            where (e->>'hora')::int = 23), 1, 'hora local (23 h)');
select is((select (j->>'pacientes_atendidos')::int from r), 1, 'pacientes atendidos (realizado)');
select is((select (j->>'pacientes_novos')::int from r), 0, 'nenhum paciente criado no período futuro');
select is((select (public.indicadores_agenda((now() at time zone 'America/Sao_Paulo')::date,
                                              (select d from ref))->>'pacientes_novos')::int),
          2, 'pacientes novos no período de hoje');
select ok((select position('Sigiloso' in j::text) = 0 and position('sigiloso' in j::text) = 0
                  and position('e1e1e1e1-1111' in j::text) = 0 from r),
          'nenhum nome, e-mail ou id de paciente no resultado');

select throws_ok($$ select public.indicadores_agenda(current_date, current_date - 1) $$,
                 '22023', 'Período inválido.', 'período invertido é recusado');
select throws_ok($$ select public.indicadores_agenda(current_date, current_date + 400) $$,
                 '22023', null, 'período maior que 367 dias é recusado');

-- ---------------------------------------------------------------- como K
select set_config('request.jwt.claims', '{"sub":"f2f2f2f2-0000-0000-0000-00000000000f","role":"authenticated"}', true);
select is(public.indicadores_agenda((select d from ref), (select d from ref) + 1)->'por_dia', '[]'::jsonb,
          'K não vê os atendimentos de J');

select * from finish();
rollback;
