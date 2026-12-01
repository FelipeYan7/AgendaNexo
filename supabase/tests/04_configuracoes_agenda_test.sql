-- Configuração da agenda: isolamento entre psicólogos e validações no banco
-- (jornada, limites de ocupação, UF, município e fuso). Dados fictícios.
begin;
select plan(34);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('dddddddd-0000-0000-0000-000000000004', 'psicologa.d@exemplo.test', '{"nome":"Psicóloga D"}', 'authenticated', 'authenticated'),
  ('eeeeeeee-0000-0000-0000-000000000005', 'psicologo.e@exemplo.test', '{"nome":"Psicólogo E"}', 'authenticated', 'authenticated');

-- ------------------------------------------------- função de validação pura
select ok(public.jornada_valida('{}'), 'jornada vazia (nenhum dia) é válida');
select ok(public.jornada_valida('{"1":[["08:00","12:00"],["13:00","18:00"]],"6":[]}'),
          'vários intervalos e dia sem atendimento');
select ok(public.jornada_valida('{"7":[["18:00","24:00"]]}'), '24:00 aceito como fim do dia');
select ok(not public.jornada_valida('{"8":[]}'), 'dia 8 não existe');
select ok(not public.jornada_valida('{"0":[]}'), 'dia 0 não existe');
select ok(not public.jornada_valida('{"1":[["12:00","08:00"]]}'), 'início depois do fim');
select ok(not public.jornada_valida('{"1":[["08:00","08:00"]]}'), 'intervalo vazio');
select ok(not public.jornada_valida('{"1":[["08:00","12:00"],["11:00","13:00"]]}'), 'intervalos sobrepostos');
select ok(not public.jornada_valida('{"1":[["13:00","18:00"],["08:00","12:00"]]}'), 'intervalos fora de ordem');
select ok(not public.jornada_valida('{"1":[["8:00","12:00"]]}'), 'hora sem dois dígitos');
select ok(not public.jornada_valida('{"1":[["24:00","24:00"]]}'), '24:00 não pode ser início');
select ok(not public.jornada_valida('{"1":[["08:00"]]}'), 'intervalo incompleto');
select ok(not public.jornada_valida('{"1":"08:00-12:00"}'), 'dia que não é lista');
select ok(not public.jornada_valida('[]'), 'jornada que não é objeto');
select ok(not public.jornada_valida(
  '{"1":[["01:00","02:00"],["03:00","04:00"],["05:00","06:00"],["07:00","08:00"],["09:00","10:00"],["11:00","12:00"],["13:00","14:00"]]}'),
  'mais de 6 intervalos no dia');

-- ---------------------------------------------------------------- como D
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"dddddddd-0000-0000-0000-000000000004","role":"authenticated"}', true);

select lives_ok(
  $$ insert into public.configuracoes_agenda (jornada, uf, municipio, fuso)
     values ('{"1":[["09:00","12:00"]],"2":[]}', 'SP', 'São Caetano do Sul', 'America/Sao_Paulo') $$,
  'D grava a própria configuração');

select is((select psicologo_id from public.configuracoes_agenda),
          'dddddddd-0000-0000-0000-000000000004'::uuid, 'psicologo_id vem de auth.uid()');

select is((select array[limite_baixa, limite_moderada, limite_alta]::int[] from public.configuracoes_agenda),
          array[40, 75, 100], 'limites padrão');

select ok((select feriados_indisponiveis from public.configuracoes_agenda), 'feriados indisponíveis por padrão');

select throws_ok(
  $$ insert into public.configuracoes_agenda (jornada) values ('{}') $$,
  '23505', null, 'só uma configuração por psicólogo');

select throws_ok(
  $$ insert into public.configuracoes_agenda (psicologo_id, jornada)
     values ('eeeeeeee-0000-0000-0000-000000000005', '{}') $$,
  '42501', null, 'cliente não define psicologo_id');

select throws_ok($$ update public.configuracoes_agenda set jornada = '{"1":[["12:00","08:00"]]}' $$,
                 '23514', null, 'banco recusa jornada inválida');
select throws_ok($$ update public.configuracoes_agenda set limite_baixa = 80 $$,
                 '23514', null, 'limites fora de ordem são recusados');
select throws_ok($$ update public.configuracoes_agenda set limite_alta = 101 $$,
                 '23514', null, 'limite acima de 100% é recusado');
select throws_ok($$ update public.configuracoes_agenda set uf = 'XX' $$,
                 '23514', null, 'UF inexistente é recusada');
select throws_ok($$ update public.configuracoes_agenda set municipio = 'X' $$,
                 '23514', null, 'município curto demais é recusado');
select throws_ok($$ update public.configuracoes_agenda set fuso = 'Brasil/Inventado' $$,
                 '23514', null, 'fuso desconhecido é recusado');
select lives_ok($$ update public.configuracoes_agenda
                     set fuso = 'America/Manaus', limite_baixa = 30, limite_moderada = 60, limite_alta = 90,
                         uf = null, municipio = null, feriados_indisponiveis = false $$,
                'atualização válida é aceita');
select throws_ok($$ delete from public.configuracoes_agenda $$,
                 '42501', null, 'cliente não exclui a configuração');

-- ---------------------------------------------------------------- como E
select set_config('request.jwt.claims', '{"sub":"eeeeeeee-0000-0000-0000-000000000005","role":"authenticated"}', true);

select is_empty('select * from public.configuracoes_agenda', 'E não vê a configuração de D');
select is_empty($$ update public.configuracoes_agenda set uf = 'RJ' returning psicologo_id $$,
                'E não altera a configuração de D');
select lives_ok($$ insert into public.configuracoes_agenda (jornada) values ('{}') $$,
                'E grava a própria configuração (sem atendimento em nenhum dia)');

-- ---------------------------------------------------------------- anon
reset role;
set local role anon;
select throws_ok('select * from public.configuracoes_agenda', '42501', null, 'anon não lê configurações');

-- ------------------------------------------------ confere como superusuário
reset role;
select is((select fuso from public.configuracoes_agenda
            where psicologo_id = 'dddddddd-0000-0000-0000-000000000004'),
          'America/Manaus', 'configuração de D intacta após tentativa de E');

select * from finish();
rollback;
