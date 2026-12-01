-- =============================================================================
-- Indicadores da agenda (RF03, BI): agregação no banco para a tela de
-- indicadores do app.
--
--  * SECURITY INVOKER: roda com as permissões de quem chama; a RLS das
--    tabelas continua valendo, e ainda filtramos por auth.uid().
--  * Devolve só números agregados: nenhum nome, telefone, e-mail ou id
--    de paciente.
--  * Dias contados no fuso configurado pelo psicólogo
--    (configuracoes_agenda.fuso; padrão America/Sao_Paulo).
--  * A capacidade (jornada, feriados nacionais calculados no app,
--    bloqueios) é calculada no app com a mesma regra da agenda; aqui vêm
--    os minutos agendados por dia e situação.
--
-- Migration ADITIVA: só cria uma função nova.
-- =============================================================================

create function public.indicadores_agenda(p_de date, p_ate date)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid       uuid := (select auth.uid());
  v_fuso      text;
  v_inicio    timestamptz;
  v_fim       timestamptz;
  v_resultado jsonb;
begin
  if v_uid is null then
    raise exception 'Sessão obrigatória.' using errcode = '42501';
  end if;
  if p_de is null or p_ate is null or p_ate < p_de then
    raise exception 'Período inválido.' using errcode = '22023';
  end if;
  if p_ate - p_de > 366 then
    raise exception 'O período pode ter no máximo 367 dias.' using errcode = '22023';
  end if;

  select coalesce(
    (select c.fuso from public.configuracoes_agenda c where c.psicologo_id = v_uid),
    'America/Sao_Paulo'
  ) into v_fuso;

  -- Meia-noite local do primeiro dia até a meia-noite local após o último.
  v_inicio := p_de::timestamp at time zone v_fuso;
  v_fim    := (p_ate + 1)::timestamp at time zone v_fuso;

  with base as (
    select (a.inicio at time zone v_fuso)::date                   as dia,
           extract(hour from a.inicio at time zone v_fuso)::int    as hora,
           a.status,
           a.paciente_id,
           (extract(epoch from (a.fim - a.inicio)) / 60)::int      as minutos
      from public.agendamentos a
     where a.psicologo_id = v_uid
       and a.excluido_em is null
       and a.inicio >= v_inicio
       and a.inicio <  v_fim
  )
  select jsonb_build_object(
    'fuso', v_fuso,
    -- Quantidade e minutos por dia e situação.
    'por_dia', coalesce((
      select jsonb_agg(
               jsonb_build_object('dia', d.dia, 'status', d.status,
                                  'quantidade', d.quantidade, 'minutos', d.minutos)
               order by d.dia, d.status)
        from (select dia, status, count(*)::int as quantidade, sum(minutos)::int as minutos
                from base group by dia, status) d
    ), '[]'::jsonb),
    -- Horário de início dos atendimentos não cancelados.
    'por_hora', coalesce((
      select jsonb_agg(jsonb_build_object('hora', h.hora, 'quantidade', h.quantidade)
                       order by h.hora)
        from (select hora, count(*)::int as quantidade
                from base where status <> 'cancelado' group by hora) h
    ), '[]'::jsonb),
    -- Contagens de pacientes (sem identificá-los).
    'pacientes_atendidos', (
      select count(distinct paciente_id)::int from base where status = 'realizado'
    ),
    'pacientes_novos', (
      select count(*)::int
        from public.pacientes p
       where p.psicologo_id = v_uid
         and p.criado_em >= v_inicio
         and p.criado_em <  v_fim
    )
  ) into v_resultado;

  return v_resultado;
end;
$$;

revoke all on function public.indicadores_agenda(date, date) from public, anon;
grant execute on function public.indicadores_agenda(date, date) to authenticated;
