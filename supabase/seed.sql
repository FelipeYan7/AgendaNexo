-- =============================================================================
-- Dados de DEMONSTRAÇÃO do AgendaNexo — SOMENTE para o Supabase LOCAL.
--
-- Roda automaticamente em `npx supabase db reset` (banco local recriado do
-- zero). Tudo aqui é inventado: nomes "Fictício(a)", e-mails @exemplo.test
-- e telefones de exemplo. Nunca coloque dados reais de pacientes aqui.
--
-- Cria:
--  * a conta de demonstração demo@exemplo.test (senha abaixo, só local);
--  * 16 pacientes fictícios (2 inativos);
--  * atendimentos de 2 meses atrás até o fim do próximo mês, relativos à
--    data de hoje, com situações variadas (realizado, falta, cancelado,
--    agendado), durações diferentes e dias de ocupação baixa, moderada,
--    alta e lotada;
--  * configuração da agenda, feriados personalizados e bloqueios.
--
-- Proteção: o script é interrompido se o banco já tiver qualquer conta que
-- não seja @exemplo.test (para nunca misturar com dados reais).
-- =============================================================================

do $$
begin
  if exists (select 1 from auth.users where email not like '%@exemplo.test') then
    raise exception 'Seed de demonstração recusado: o banco tem contas reais.';
  end if;
end;
$$;

-- -----------------------------------------------------------------------------
-- Conta de demonstração. Senha (somente local): Demo2026
-- -----------------------------------------------------------------------------
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
) values (
  '00000000-0000-0000-0000-000000000000',
  'de000000-0000-4000-8000-000000000001',
  'authenticated', 'authenticated', 'demo@exemplo.test',
  extensions.crypt('Demo2026', extensions.gen_salt('bf')),
  now(),
  '{"provider":"email","providers":["email"]}',
  '{"nome":"Psicóloga Demonstração"}',
  now() - interval '90 days', now(),
  '', '', '', ''
);

insert into auth.identities (
  id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
) values (
  gen_random_uuid(),
  'de000000-0000-4000-8000-000000000001',
  'de000000-0000-4000-8000-000000000001',
  jsonb_build_object('sub', 'de000000-0000-4000-8000-000000000001',
                     'email', 'demo@exemplo.test', 'email_verified', true),
  'email', now(), now(), now()
);
-- O perfil é criado pelo trigger ao_criar_usuario_criar_perfil.

-- Jornada padrão (seg–sex, 08–12 e 13–18), São Paulo.
insert into public.configuracoes_agenda (psicologo_id, uf, municipio)
values ('de000000-0000-4000-8000-000000000001', 'SP', 'São Paulo');

-- -----------------------------------------------------------------------------
-- Pacientes fictícios
-- -----------------------------------------------------------------------------
insert into public.pacientes (psicologo_id, nome, telefone, email, ativo, criado_em)
select 'de000000-0000-4000-8000-000000000001',
       p.nome, p.telefone, p.email, p.ativo,
       now() - make_interval(days => 85 - p.ordem * 5)
  from (values
    (1,  'Ana Fictícia Souza',        '11988880001', 'ana.ficticia@exemplo.test',      true),
    (2,  'Bruno Fictício Lima',       '11988880002', null,                             true),
    (3,  'Carla Fictícia Mendes',     '1133330003',  'carla.ficticia@exemplo.test',    true),
    (4,  'Daniel Fictício Rocha',     '11988880004', null,                             true),
    (5,  'Eduarda Fictícia Alves',    '21988880005', 'eduarda.ficticia@exemplo.test',  true),
    (6,  'Felipe Fictício Nunes',     '11988880006', null,                             true),
    (7,  'Gabriela Fictícia Costa',   '11988880007', 'gabriela.ficticia@exemplo.test', true),
    (8,  'Henrique Fictício Dias',    '31988880008', null,                             true),
    (9,  'Isabela Fictícia Prado',    '11988880009', 'isabela.ficticia@exemplo.test',  true),
    (10, 'João Fictício Teixeira',    '11988880010', null,                             true),
    (11, 'Larissa Fictícia Moura',    '11988880011', 'larissa.ficticia@exemplo.test',  true),
    (12, 'Marcos Fictício Barros',    '1133330012',  null,                             true),
    (13, 'Natália Fictícia Ribeiro',  '11988880013', 'natalia.ficticia@exemplo.test',  true),
    (14, 'Otávio Fictício Freitas',   '11988880014', null,                             true),
    (15, 'Paula Fictícia Inativa',    '11988880015', null,                             false),
    (16, 'Rafael Fictício Inativo',   '11988880016', null,                             false)
  ) as p(ordem, nome, telefone, email, ativo);

-- -----------------------------------------------------------------------------
-- Atendimentos: de 2 meses atrás até o fim do próximo mês (dias úteis).
-- Padrão por dia útil (n = contador de dias úteis):
--   n % 5 = 0 → ocupação baixa    (1 atendimento de 50 min)
--   n % 5 = 1 → moderada          (5 × 50 min)
--   n % 5 = 2 → alta              (9 × 50 min = 83%)
--   n % 5 = 3 → lotada            (9 × 60 min = 100%)
--   n % 5 = 4 → durações variadas (30, 45, 50 e 90 min)
-- Passado: realizado, com algumas faltas e cancelamentos.
-- Futuro: agendado, com alguns cancelamentos.
-- Os triggers são desligados só aqui para gravar o histórico (RN02 recusa
-- datas passadas); as constraints continuam valendo.
-- -----------------------------------------------------------------------------
set session_replication_role = replica;

do $$
declare
  v_psi      constant uuid := 'de000000-0000-4000-8000-000000000001';
  v_fuso     constant text := 'America/Sao_Paulo';
  v_hoje     date := (now() at time zone v_fuso)::date;
  v_de       date := (date_trunc('month', v_hoje) - interval '2 months')::date;
  v_ate      date := (date_trunc('month', v_hoje) + interval '2 months' - interval '1 day')::date;
  v_bloqueio date := (date_trunc('month', v_hoje) + interval '1 month' + interval '9 days')::date;
  v_pacientes uuid[];
  v_dia      date;
  v_n        int := 0;
  v_k        int := 0;
  v_inicio   timestamptz;
  v_status   public.agendamento_status;
  v_slot     record;
begin
  select array_agg(id order by nome) into v_pacientes
    from public.pacientes where psicologo_id = v_psi and ativo;

  for v_dia in select generate_series(v_de, v_ate, interval '1 day')::date loop
    continue when extract(isodow from v_dia) > 5;
    -- Feriados nacionais de data fixa, o dia bloqueado e a folga pessoal:
    -- sem atendimentos.
    continue when to_char(v_dia, 'MM-DD') in
      ('01-01','04-21','05-01','09-07','10-12','11-02','11-15','11-20','12-25');
    continue when v_dia in (v_bloqueio, v_hoje + 14);  -- bloqueio e folga pessoal
    v_n := v_n + 1;

    for v_slot in
      select * from (values
        -- modo, hora, minutos
        (0, '09:00'::time, 50),
        (1, '08:00', 50), (1, '10:00', 50), (1, '11:00', 50), (1, '14:00', 50), (1, '16:00', 50),
        (2, '08:00', 50), (2, '09:00', 50), (2, '10:00', 50), (2, '11:00', 50),
        (2, '13:00', 50), (2, '14:00', 50), (2, '15:00', 50), (2, '16:00', 50), (2, '17:00', 50),
        (3, '08:00', 60), (3, '09:00', 60), (3, '10:00', 60), (3, '11:00', 60),
        (3, '13:00', 60), (3, '14:00', 60), (3, '15:00', 60), (3, '16:00', 60), (3, '17:00', 60),
        (4, '08:00', 50), (4, '09:00', 30), (4, '10:00', 45), (4, '13:00', 90), (4, '15:00', 50)
      ) as s(modo, hora, minutos)
      where s.modo = v_n % 5
      order by s.hora
    loop
      v_k := v_k + 1;
      v_inicio := (v_dia + v_slot.hora)::timestamp at time zone v_fuso;
      v_status := case
        when v_inicio < now() then
          case when v_k % 11 = 0 then 'cancelado'
               when v_k % 7 = 0  then 'falta'
               else 'realizado' end
        else
          case when v_k % 9 = 0 then 'cancelado' else 'agendado' end
      end;
      insert into public.agendamentos (psicologo_id, paciente_id, inicio, fim, status)
      values (v_psi,
              v_pacientes[1 + (v_k % array_length(v_pacientes, 1))],
              v_inicio,
              v_inicio + make_interval(mins => v_slot.minutos),
              v_status);
    end loop;
  end loop;

  -- Um atendimento mantido dentro do bloqueio do próximo mês (para ver o
  -- aviso "atendimento mantido").
  insert into public.agendamentos (psicologo_id, paciente_id, inicio, fim)
  values (v_psi, v_pacientes[1],
          (v_bloqueio + time '10:00')::timestamp at time zone v_fuso,
          (v_bloqueio + time '10:50')::timestamp at time zone v_fuso);

  -- Bloqueios: dia inteiro no próximo mês e uma tarde na semana que vem.
  insert into public.bloqueios_agenda (psicologo_id, inicio, fim, motivo) values
    (v_psi,
     v_bloqueio::timestamp at time zone v_fuso,
     (v_bloqueio + 1)::timestamp at time zone v_fuso,
     'Congresso (teste)'),
    (v_psi,
     (v_hoje + 7 + time '13:00')::timestamp at time zone v_fuso,
     (v_hoje + 7 + time '18:00')::timestamp at time zone v_fuso,
     'Supervisão (teste)');

  -- Feriados personalizados: municipal anual e uma folga pessoal.
  insert into public.feriados_personalizados (psicologo_id, nome, abrangencia, dia, mes)
  values (v_psi, 'Aniversário da cidade (teste)', 'municipal', 25, 1);
  insert into public.feriados_personalizados (psicologo_id, nome, abrangencia, data)
  values (v_psi, 'Folga pessoal (teste)', 'pessoal', v_hoje + 14);
end;
$$;

set session_replication_role = origin;
