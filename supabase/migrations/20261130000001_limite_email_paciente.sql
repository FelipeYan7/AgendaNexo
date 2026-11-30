-- =============================================================================
-- Limita o e-mail do paciente a 254 caracteres (limite prático da RFC 5321),
-- o mesmo que o app aplica no formulário. O banco é a autoridade: sem esta
-- regra, um cliente que ignorasse a validação do app gravaria textos
-- arbitrariamente longos.
-- =============================================================================
alter table public.pacientes
  add constraint pacientes_email_tamanho
  check (email is null or char_length(email) <= 254);
