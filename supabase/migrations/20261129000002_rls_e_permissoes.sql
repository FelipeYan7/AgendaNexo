-- =============================================================================
-- Row Level Security e permissões.
-- Princípios:
--  * RLS habilitada em todas as tabelas expostas;
--  * uma policy por operação, sempre "to authenticated";
--  * anon não acessa nada;
--  * grants por coluna: o cliente não pode definir psicologo_id, versao etc.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Funções: ninguém além do banco executa as funções de trigger.
-- -----------------------------------------------------------------------------
revoke all on function public.definir_atualizado_em()        from public, anon, authenticated;
revoke all on function public.criar_perfil_novo_usuario()    from public, anon, authenticated;
revoke all on function public.validar_agendamento_futuro()   from public, anon, authenticated;
revoke all on function public.controlar_versao_agendamento() from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- Habilita RLS
-- -----------------------------------------------------------------------------
alter table public.perfis             enable row level security;
alter table public.pacientes          enable row level security;
alter table public.agendamentos       enable row level security;
alter table public.integracoes_google enable row level security;

-- -----------------------------------------------------------------------------
-- Remove privilégios padrão e concede apenas o necessário
-- -----------------------------------------------------------------------------
revoke all on table public.perfis, public.pacientes, public.agendamentos, public.integracoes_google
  from anon, authenticated;

-- perfis: criado por trigger; o psicólogo só lê e altera o próprio nome.
grant select on table public.perfis to authenticated;
grant update (nome) on table public.perfis to authenticated;

-- pacientes
grant select, delete on table public.pacientes to authenticated;
grant insert (id, nome, telefone, email, ativo) on table public.pacientes to authenticated;
grant update (nome, telefone, email, ativo)     on table public.pacientes to authenticated;

-- agendamentos: o cliente pode registrar o resultado da sincronização,
-- mas versao/google_event_id/psicologo_id são controlados pelo banco.
grant select, delete on table public.agendamentos to authenticated;
grant insert (id, paciente_id, inicio, fim, status) on table public.agendamentos to authenticated;
grant update (paciente_id, inicio, fim, status, excluido_em,
              sinc_status, sinc_versao, sinc_erro, sinc_em)
  on table public.agendamentos to authenticated;

-- integracoes_google
grant select, delete on table public.integracoes_google to authenticated;
grant insert (calendario_id, ativo) on table public.integracoes_google to authenticated;
grant update (calendario_id, ativo) on table public.integracoes_google to authenticated;

-- -----------------------------------------------------------------------------
-- Policies: perfis
-- -----------------------------------------------------------------------------
create policy "perfis: ler o próprio"
  on public.perfis for select to authenticated
  using ((select auth.uid()) = id);

create policy "perfis: atualizar o próprio"
  on public.perfis for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- -----------------------------------------------------------------------------
-- Policies: pacientes
-- -----------------------------------------------------------------------------
create policy "pacientes: ler os próprios"
  on public.pacientes for select to authenticated
  using ((select auth.uid()) = psicologo_id);

create policy "pacientes: inserir para si"
  on public.pacientes for insert to authenticated
  with check ((select auth.uid()) = psicologo_id);

create policy "pacientes: atualizar os próprios"
  on public.pacientes for update to authenticated
  using ((select auth.uid()) = psicologo_id)
  with check ((select auth.uid()) = psicologo_id);

create policy "pacientes: excluir os próprios"
  on public.pacientes for delete to authenticated
  using ((select auth.uid()) = psicologo_id);

-- -----------------------------------------------------------------------------
-- Policies: agendamentos
-- -----------------------------------------------------------------------------
create policy "agendamentos: ler os próprios"
  on public.agendamentos for select to authenticated
  using ((select auth.uid()) = psicologo_id);

create policy "agendamentos: inserir para si"
  on public.agendamentos for insert to authenticated
  with check ((select auth.uid()) = psicologo_id);

create policy "agendamentos: atualizar os próprios"
  on public.agendamentos for update to authenticated
  using ((select auth.uid()) = psicologo_id)
  with check ((select auth.uid()) = psicologo_id);

create policy "agendamentos: excluir os próprios"
  on public.agendamentos for delete to authenticated
  using ((select auth.uid()) = psicologo_id);

-- -----------------------------------------------------------------------------
-- Policies: integracoes_google
-- -----------------------------------------------------------------------------
create policy "integracoes_google: ler a própria"
  on public.integracoes_google for select to authenticated
  using ((select auth.uid()) = psicologo_id);

create policy "integracoes_google: inserir para si"
  on public.integracoes_google for insert to authenticated
  with check ((select auth.uid()) = psicologo_id);

create policy "integracoes_google: atualizar a própria"
  on public.integracoes_google for update to authenticated
  using ((select auth.uid()) = psicologo_id)
  with check ((select auth.uid()) = psicologo_id);

create policy "integracoes_google: excluir a própria"
  on public.integracoes_google for delete to authenticated
  using ((select auth.uid()) = psicologo_id);
