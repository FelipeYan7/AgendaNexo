-- =============================================================================
-- Feriados cadastrados pelo psicólogo: estaduais, municipais e folgas
-- pessoais. Os nacionais são calculados no app (datas fixas + móveis a
-- partir da Páscoa) e não ficam no banco.
--
-- Cada feriado é ANUAL (repete em dia/mês) ou numa DATA ÚNICA.
-- Só identifica o dia na agenda (aviso ao agendar); não bloqueia atendimentos.
--
-- Migration ADITIVA: só cria objetos novos.
-- =============================================================================

create type public.abrangencia_feriado as enum ('estadual', 'municipal', 'pessoal');

create table public.feriados_personalizados (
  id             uuid primary key default gen_random_uuid(),
  psicologo_id   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  nome           text not null check (char_length(btrim(nome)) between 2 and 80),
  abrangencia    public.abrangencia_feriado not null,

  -- Data única (não se repete)...
  data           date,
  -- ...ou dia/mês de um feriado anual.
  dia            smallint,
  mes            smallint,

  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now(),

  constraint feriados_personalizados_anual_ou_unico check (
    (data is not null and dia is null and mes is null)
    or
    (data is null and dia is not null and mes is not null)
  ),
  -- Dia válido para o mês (29/02 permitido: o anual só ocorre em ano
  -- bissexto).
  constraint feriados_personalizados_dia_mes_valido check (
    mes is null or (
      mes between 1 and 12
      and dia between 1 and (case mes when 2 then 29 when 4 then 30 when 6 then 30
                                      when 9 then 30 when 11 then 30 else 31 end)
    )
  )
);

-- Sem duplicar o mesmo dia para o mesmo psicólogo.
create unique index feriados_personalizados_data_unica_idx
  on public.feriados_personalizados (psicologo_id, data) where data is not null;
create unique index feriados_personalizados_anual_unico_idx
  on public.feriados_personalizados (psicologo_id, mes, dia) where data is null;

create trigger feriados_personalizados_atualizado_em
  before update on public.feriados_personalizados
  for each row execute function public.definir_atualizado_em();

-- -----------------------------------------------------------------------------
-- Segurança: RLS + permissões só nas colunas editáveis
-- -----------------------------------------------------------------------------
alter table public.feriados_personalizados enable row level security;

revoke all on table public.feriados_personalizados from anon, authenticated;
grant select, delete on table public.feriados_personalizados to authenticated;
grant insert (nome, abrangencia, data, dia, mes) on table public.feriados_personalizados to authenticated;
grant update (nome, abrangencia, data, dia, mes) on table public.feriados_personalizados to authenticated;

create policy "feriados_personalizados: ler os próprios"
  on public.feriados_personalizados for select to authenticated
  using ((select auth.uid()) = psicologo_id);

create policy "feriados_personalizados: inserir para si"
  on public.feriados_personalizados for insert to authenticated
  with check ((select auth.uid()) = psicologo_id);

create policy "feriados_personalizados: atualizar os próprios"
  on public.feriados_personalizados for update to authenticated
  using ((select auth.uid()) = psicologo_id)
  with check ((select auth.uid()) = psicologo_id);

create policy "feriados_personalizados: excluir os próprios"
  on public.feriados_personalizados for delete to authenticated
  using ((select auth.uid()) = psicologo_id);
