-- =============================================================================
-- Bloqueios da agenda: períodos em que o psicólogo não atende (férias,
-- congresso, compromisso). Um bloqueio pode cobrir dias inteiros ou só
-- algumas horas.
--
-- Regras (validadas aqui, não só no app):
--  * não é possível criar, mover ou reativar um atendimento dentro de um
--    bloqueio;
--  * mudar só a situação de um atendimento que já estava no período
--    continua permitido (ex.: marcar como "Realizado" ou "Cancelado");
--  * atendimentos existentes NUNCA são cancelados automaticamente ao
--    criar um bloqueio: o app só avisa e lista;
--  * bloqueios do mesmo psicólogo não se sobrepõem (evita contar duas
--    vezes o mesmo período no cálculo de ocupação).
--
-- Corrida entre "criar bloqueio" e "criar atendimento": os dois triggers
-- pegam a mesma trava transacional por psicólogo (pg_advisory_xact_lock).
--
-- Migration ADITIVA: só cria objetos novos.
-- =============================================================================

create table public.bloqueios_agenda (
  id             uuid primary key default gen_random_uuid(),
  psicologo_id   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  inicio         timestamptz not null,
  fim            timestamptz not null,
  -- Descrição curta e opcional ("Férias", "Congresso"). Nada clínico.
  motivo         text check (motivo is null or char_length(btrim(motivo)) between 1 and 80),

  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now(),

  constraint bloqueios_agenda_fim_apos_inicio check (fim > inicio),
  constraint bloqueios_agenda_duracao_maxima check (fim - inicio <= interval '366 days'),
  constraint bloqueios_agenda_sem_sobreposicao
    exclude using gist (
      psicologo_id with =,
      tstzrange(inicio, fim) with &&
    )
);

create index bloqueios_agenda_psicologo_inicio_idx on public.bloqueios_agenda (psicologo_id, inicio);

create trigger bloqueios_agenda_atualizado_em
  before update on public.bloqueios_agenda
  for each row execute function public.definir_atualizado_em();

-- -----------------------------------------------------------------------------
-- Trava por psicólogo: os dois triggers abaixo usam a mesma chave
-- hashtextextended('agenda:' || psicologo_id, 0).
-- -----------------------------------------------------------------------------

-- Bloqueio novo ou alterado: só pega a trava, para esperar atendimentos
-- sendo gravados no mesmo instante (e vice-versa).
create function public.travar_ao_gravar_bloqueio()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtextextended('agenda:' || new.psicologo_id::text, 0));
  return new;
end;
$$;

create trigger bloqueios_agenda_travar
  before insert or update on public.bloqueios_agenda
  for each row execute function public.travar_ao_gravar_bloqueio();

-- Atendimento: recusa criar, mover ou reativar dentro de um bloqueio.
-- SECURITY DEFINER para consultar os bloqueios do próprio psicólogo do
-- registro independentemente de quem grava; não devolve dados, só recusa.
create function public.validar_agendamento_fora_de_bloqueio()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_motivo text;
begin
  -- Só importa o atendimento que ocupa a agenda. Horário invertido fica
  -- para o CHECK agendamentos_fim_apos_inicio, que dá o erro certo.
  if new.status <> 'agendado' or new.excluido_em is not null
     or new.fim <= new.inicio then
    return new;
  end if;

  -- Em update, só verifica se mudou o horário ou se foi reativado
  -- (outra situação → agendado, ou exclusão desfeita).
  if tg_op = 'UPDATE'
     and new.inicio = old.inicio and new.fim = old.fim
     and old.status = 'agendado' and old.excluido_em is null then
    return new;
  end if;

  perform pg_advisory_xact_lock(hashtextextended('agenda:' || new.psicologo_id::text, 0));

  -- Consulta depois da trava: em READ COMMITTED enxerga um bloqueio que
  -- outra transação acabou de gravar.
  select coalesce(b.motivo, '') into v_motivo
    from public.bloqueios_agenda b
   where b.psicologo_id = new.psicologo_id
     and tstzrange(b.inicio, b.fim) && tstzrange(new.inicio, new.fim)
   limit 1;

  if found then
    raise exception 'Horário bloqueado na agenda.'
      using errcode = 'check_violation',
            constraint = 'agendamentos_fora_de_bloqueio',
            detail = v_motivo;
  end if;

  return new;
end;
$$;

create trigger agendamentos_validar_bloqueio
  before insert or update on public.agendamentos
  for each row execute function public.validar_agendamento_fora_de_bloqueio();

-- -----------------------------------------------------------------------------
-- Segurança: RLS + permissões só nas colunas editáveis
-- -----------------------------------------------------------------------------
revoke all on function public.travar_ao_gravar_bloqueio() from public, anon, authenticated;
revoke all on function public.validar_agendamento_fora_de_bloqueio() from public, anon, authenticated;

alter table public.bloqueios_agenda enable row level security;

revoke all on table public.bloqueios_agenda from anon, authenticated;
grant select, delete on table public.bloqueios_agenda to authenticated;
grant insert (inicio, fim, motivo) on table public.bloqueios_agenda to authenticated;
grant update (inicio, fim, motivo) on table public.bloqueios_agenda to authenticated;

create policy "bloqueios_agenda: ler os próprios"
  on public.bloqueios_agenda for select to authenticated
  using ((select auth.uid()) = psicologo_id);

create policy "bloqueios_agenda: inserir para si"
  on public.bloqueios_agenda for insert to authenticated
  with check ((select auth.uid()) = psicologo_id);

create policy "bloqueios_agenda: atualizar os próprios"
  on public.bloqueios_agenda for update to authenticated
  using ((select auth.uid()) = psicologo_id)
  with check ((select auth.uid()) = psicologo_id);

create policy "bloqueios_agenda: excluir os próprios"
  on public.bloqueios_agenda for delete to authenticated
  using ((select auth.uid()) = psicologo_id);
