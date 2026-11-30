-- =============================================================================
-- Esquema inicial: perfis, pacientes, agendamentos e integração Google.
-- Regras de negócio garantidas no banco (o app valida também, mas o banco é a
-- autoridade). Nenhum dado clínico é armazenado.
-- =============================================================================

create extension if not exists btree_gist with schema extensions;

-- -----------------------------------------------------------------------------
-- Tipos
-- -----------------------------------------------------------------------------
create type public.agendamento_status as enum ('agendado', 'realizado', 'cancelado', 'falta');

-- pendente:     alteração ainda não enviada ao Google Calendar
-- sincronizado: Google reflete a versão atual do agendamento
-- erro:         última tentativa falhou (ver sinc_erro); será tentada de novo
-- desativada:   psicólogo não conectou o Google Calendar
create type public.sinc_status as enum ('pendente', 'sincronizado', 'erro', 'desativada');

-- -----------------------------------------------------------------------------
-- Função utilitária: mantém atualizado_em
-- -----------------------------------------------------------------------------
create function public.definir_atualizado_em()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.atualizado_em := now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- perfis: dados mínimos do psicólogo (1:1 com auth.users)
-- -----------------------------------------------------------------------------
create table public.perfis (
  id            uuid primary key references auth.users (id) on delete cascade,
  nome          text not null check (char_length(btrim(nome)) between 2 and 120),
  criado_em     timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create trigger perfis_atualizado_em
  before update on public.perfis
  for each row execute function public.definir_atualizado_em();

-- Cria o perfil automaticamente no cadastro (nome vem do metadata do sign-up).
create function public.criar_perfil_novo_usuario()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(new.raw_user_meta_data ->> 'nome', ''));
begin
  if char_length(v_nome) < 2 then
    v_nome := split_part(coalesce(new.email, 'Psicólogo(a)'), '@', 1);
  end if;
  insert into public.perfis (id, nome) values (new.id, left(v_nome, 120));
  return new;
end;
$$;

create trigger ao_criar_usuario_criar_perfil
  after insert on auth.users
  for each row execute function public.criar_perfil_novo_usuario();

-- -----------------------------------------------------------------------------
-- pacientes: cadastro mínimo, sem informações clínicas
-- -----------------------------------------------------------------------------
create table public.pacientes (
  id            uuid primary key default gen_random_uuid(),
  psicologo_id  uuid not null default auth.uid() references auth.users (id) on delete cascade,
  nome          text not null check (char_length(btrim(nome)) between 2 and 120),
  telefone      text not null check (telefone ~ '^[0-9]{10,11}$'),          -- só dígitos, DDD + número
  email         text check (email is null or email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  ativo         boolean not null default true,
  criado_em     timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  -- Permite a FK composta em agendamentos (paciente sempre do mesmo psicólogo).
  constraint pacientes_id_psicologo_unico unique (id, psicologo_id)
);

create index pacientes_psicologo_nome_idx on public.pacientes (psicologo_id, nome);

create trigger pacientes_atualizado_em
  before update on public.pacientes
  for each row execute function public.definir_atualizado_em();

-- -----------------------------------------------------------------------------
-- integracoes_google: configuração não secreta da integração.
-- NUNCA armazena tokens: eles ficam com o Google Play Services no aparelho.
-- -----------------------------------------------------------------------------
create table public.integracoes_google (
  psicologo_id   uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  calendario_id  text check (calendario_id is null or char_length(calendario_id) <= 1024),
  ativo          boolean not null default false,
  criado_em      timestamptz not null default now(),
  atualizado_em  timestamptz not null default now()
);

create trigger integracoes_google_atualizado_em
  before update on public.integracoes_google
  for each row execute function public.definir_atualizado_em();

-- -----------------------------------------------------------------------------
-- agendamentos
-- -----------------------------------------------------------------------------
create table public.agendamentos (
  id               uuid primary key default gen_random_uuid(),
  psicologo_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  paciente_id      uuid not null,
  inicio           timestamptz not null,
  fim              timestamptz not null,
  status           public.agendamento_status not null default 'agendado',

  -- Controle de versão para a sincronização com o Google Calendar.
  versao           integer not null default 1,
  -- ID do evento no Google = UUID sem hífens (hex ⊂ base32hex). Determinístico,
  -- o que torna a criação idempotente e evita eventos duplicados.
  google_event_id  text generated always as (replace(id::text, '-', '')) stored,
  sinc_status      public.sinc_status not null default 'desativada',
  sinc_versao      integer not null default 0,
  sinc_erro        text check (sinc_erro is null or char_length(sinc_erro) <= 500),
  sinc_em          timestamptz,
  -- Exclusão lógica temporária: aguarda remoção do evento no Google.
  excluido_em      timestamptz,

  criado_em        timestamptz not null default now(),
  atualizado_em    timestamptz not null default now(),

  constraint agendamentos_fim_apos_inicio check (fim > inicio),
  constraint agendamentos_duracao_maxima check (fim - inicio <= interval '12 hours'),
  constraint agendamentos_sinc_versao_valida check (sinc_versao between 0 and versao),

  -- O paciente precisa pertencer ao mesmo psicólogo.
  constraint agendamentos_paciente_do_psicologo
    foreign key (paciente_id, psicologo_id) references public.pacientes (id, psicologo_id),

  -- RN03 (reforçada): sem sobreposição de horários entre agendamentos ativos.
  constraint agendamentos_sem_sobreposicao
    exclude using gist (
      psicologo_id with =,
      tstzrange(inicio, fim) with &&
    ) where (status = 'agendado' and excluido_em is null)
);

create index agendamentos_psicologo_inicio_idx on public.agendamentos (psicologo_id, inicio);
create index agendamentos_paciente_idx on public.agendamentos (paciente_id);
create index agendamentos_sinc_pendente_idx on public.agendamentos (psicologo_id)
  where sinc_status in ('pendente', 'erro');

create trigger agendamentos_atualizado_em
  before update on public.agendamentos
  for each row execute function public.definir_atualizado_em();

-- RN02: não é permitido agendar (ou reagendar) para data/hora passada.
create function public.validar_agendamento_futuro()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if (tg_op = 'INSERT' or new.inicio is distinct from old.inicio) and new.inicio < now() then
    raise exception 'Não é permitido agendar em data/hora passada.'
      using errcode = 'check_violation', constraint = 'agendamentos_inicio_futuro';
  end if;
  return new;
end;
$$;

create trigger agendamentos_validar_futuro
  before insert or update on public.agendamentos
  for each row execute function public.validar_agendamento_futuro();

-- Versão e estado de sincronização são controlados pelo banco:
--  * mudanças relevantes ao evento incrementam a versão e marcam como pendente;
--  * o cliente só pode registrar o resultado de uma sincronização.
create function public.controlar_versao_agendamento()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_google_ativo boolean;
begin
  select coalesce(bool_or(g.ativo), false) into v_google_ativo
    from public.integracoes_google g
   where g.psicologo_id = new.psicologo_id;

  if tg_op = 'INSERT' then
    new.versao      := 1;
    new.sinc_versao := 0;
    new.sinc_erro   := null;
    new.sinc_em     := null;
    new.sinc_status := case when v_google_ativo then 'pendente' else 'desativada' end;
    return new;
  end if;

  new.versao := old.versao;  -- o cliente não altera a versão diretamente

  if (new.inicio, new.fim, new.status, new.paciente_id, new.excluido_em)
     is distinct from (old.inicio, old.fim, old.status, old.paciente_id, old.excluido_em) then
    new.versao      := old.versao + 1;
    new.sinc_erro   := null;
    new.sinc_status := case when v_google_ativo then 'pendente' else 'desativada' end;
  end if;

  -- Evita marcar como sincronizada uma versão que o Google ainda não recebeu
  -- (ex.: o agendamento foi editado em outro aparelho durante a sincronização).
  if new.sinc_status = 'sincronizado' and new.sinc_versao < new.versao then
    new.sinc_status := 'pendente';
  end if;

  return new;
end;
$$;

create trigger agendamentos_controlar_versao
  before insert or update on public.agendamentos
  for each row execute function public.controlar_versao_agendamento();
