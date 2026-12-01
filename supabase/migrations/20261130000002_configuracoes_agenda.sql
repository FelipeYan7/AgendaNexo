-- =============================================================================
-- Configuração da agenda de cada psicólogo: jornada de atendimento por dia da
-- semana, limites das cores de ocupação, localidade (para feriados regionais)
-- e fuso horário. Base para feriados, ocupação e indicadores.
--
-- Migration ADITIVA: só cria objetos novos; não altera tabelas existentes.
-- Sem linha gravada, o app usa a configuração padrão (mesmos valores dos
-- defaults abaixo).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Validação da jornada
--   Formato: {"1": [["08:00","12:00"], ["13:00","18:00"]], ..., "7": []}
--   Chaves "1".."7" = dias ISO (1 = segunda, 7 = domingo). Dia ausente ou
--   lista vazia = sem atendimento. Intervalos "HH:MM", início < fim, em ordem
--   e sem sobreposição; no máximo 6 por dia.
-- -----------------------------------------------------------------------------
create function public.jornada_valida(jornada jsonb)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_dia text;
  v_intervalos jsonb;
  v_intervalo jsonb;
  v_inicio text;
  v_fim text;
  v_fim_anterior text;
begin
  if jornada is null or jsonb_typeof(jornada) <> 'object' then
    return false;
  end if;

  for v_dia, v_intervalos in select key, value from jsonb_each(jornada) loop
    if v_dia not in ('1', '2', '3', '4', '5', '6', '7')
       or jsonb_typeof(v_intervalos) <> 'array'
       or jsonb_array_length(v_intervalos) > 6 then
      return false;
    end if;

    v_fim_anterior := null;
    for v_intervalo in select value from jsonb_array_elements(v_intervalos) loop
      if jsonb_typeof(v_intervalo) <> 'array'
         or jsonb_array_length(v_intervalo) <> 2
         or jsonb_typeof(v_intervalo -> 0) <> 'string'
         or jsonb_typeof(v_intervalo -> 1) <> 'string' then
        return false;
      end if;
      v_inicio := v_intervalo ->> 0;
      v_fim := v_intervalo ->> 1;
      -- "HH:MM" de 00:00 a 23:59; "24:00" aceito só como fim do dia.
      if v_inicio !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
         or v_fim !~ '^(([01][0-9]|2[0-3]):[0-5][0-9]|24:00)$'
         or v_inicio >= v_fim
         or (v_fim_anterior is not null and v_inicio < v_fim_anterior) then
        return false;
      end if;
      v_fim_anterior := v_fim;
    end loop;
  end loop;

  return true;
end;
$$;

-- -----------------------------------------------------------------------------
-- Tabela
-- -----------------------------------------------------------------------------
create table public.configuracoes_agenda (
  psicologo_id   uuid primary key default auth.uid() references auth.users (id) on delete cascade,

  -- Segunda a sexta, 08:00–12:00 e 13:00–18:00; sábado e domingo sem atendimento.
  jornada        jsonb not null default '{
                   "1": [["08:00","12:00"],["13:00","18:00"]],
                   "2": [["08:00","12:00"],["13:00","18:00"]],
                   "3": [["08:00","12:00"],["13:00","18:00"]],
                   "4": [["08:00","12:00"],["13:00","18:00"]],
                   "5": [["08:00","12:00"],["13:00","18:00"]],
                   "6": [],
                   "7": []
                 }'::jsonb,

  -- Percentual de ocupação do dia (minutos agendados ÷ capacidade):
  -- abaixo de limite_baixa = baixa; abaixo de limite_moderada = moderada;
  -- abaixo de limite_alta = alta; a partir de limite_alta = lotada.
  limite_baixa    smallint not null default 40,
  limite_moderada smallint not null default 75,
  limite_alta     smallint not null default 100,

  -- Localidade, para os feriados estaduais/municipais cadastrados.
  uf             text,
  municipio      text,

  -- Fuso usado para definir "dia" nos indicadores (o app exibe no fuso do
  -- aparelho). Validado por trigger contra pg_timezone_names.
  fuso           text not null default 'America/Sao_Paulo',

  -- Feriados contam como dia sem atendimento no cálculo da capacidade.
  -- Não impede agendar em feriado (só aviso visual).
  feriados_indisponiveis boolean not null default true,

  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now(),

  constraint configuracoes_agenda_jornada_valida check (public.jornada_valida(jornada)),
  constraint configuracoes_agenda_limites_validos check (
    limite_baixa between 1 and 100
    and limite_moderada between 1 and 100
    and limite_alta between 1 and 100
    and limite_baixa < limite_moderada
    and limite_moderada < limite_alta
  ),
  constraint configuracoes_agenda_uf_valida check (
    uf is null or uf in (
      'AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA',
      'PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO'
    )
  ),
  constraint configuracoes_agenda_municipio_valido check (
    municipio is null or char_length(btrim(municipio)) between 2 and 100
  )
);

create trigger configuracoes_agenda_atualizado_em
  before update on public.configuracoes_agenda
  for each row execute function public.definir_atualizado_em();

-- Fuso: só nomes que o próprio PostgreSQL conhece (evita erro nos
-- indicadores, que convertem horários com "at time zone").
create function public.validar_fuso_configuracao()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (select 1 from pg_catalog.pg_timezone_names where name = new.fuso) then
    raise exception 'Fuso horário inválido.'
      using errcode = 'check_violation', constraint = 'configuracoes_agenda_fuso_valido';
  end if;
  return new;
end;
$$;

create trigger configuracoes_agenda_validar_fuso
  before insert or update of fuso on public.configuracoes_agenda
  for each row execute function public.validar_fuso_configuracao();

-- -----------------------------------------------------------------------------
-- Segurança: RLS + permissões só nas colunas editáveis
-- -----------------------------------------------------------------------------
alter table public.configuracoes_agenda enable row level security;

revoke all on table public.configuracoes_agenda from anon, authenticated;
grant select on table public.configuracoes_agenda to authenticated;
grant insert (jornada, limite_baixa, limite_moderada, limite_alta, uf, municipio, fuso, feriados_indisponiveis)
  on table public.configuracoes_agenda to authenticated;
grant update (jornada, limite_baixa, limite_moderada, limite_alta, uf, municipio, fuso, feriados_indisponiveis)
  on table public.configuracoes_agenda to authenticated;

create policy "configuracoes_agenda: ler a própria"
  on public.configuracoes_agenda for select to authenticated
  using ((select auth.uid()) = psicologo_id);

create policy "configuracoes_agenda: inserir para si"
  on public.configuracoes_agenda for insert to authenticated
  with check ((select auth.uid()) = psicologo_id);

create policy "configuracoes_agenda: atualizar a própria"
  on public.configuracoes_agenda for update to authenticated
  using ((select auth.uid()) = psicologo_id)
  with check ((select auth.uid()) = psicologo_id);

-- Funções: jornada_valida roda dentro do CHECK com as permissões de quem
-- grava, então authenticated precisa executá-la (é pura, não lê tabelas).
-- A função do trigger não precisa de permissão de execução.
revoke execute on function public.jornada_valida(jsonb) from public, anon;
grant execute on function public.jornada_valida(jsonb) to authenticated;
revoke execute on function public.validar_fuso_configuracao() from public, anon, authenticated;
