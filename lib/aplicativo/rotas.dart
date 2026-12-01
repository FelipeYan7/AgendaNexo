/// Caminhos das rotas do app.
abstract final class Rotas {
  static const inicio = '/';
  static const entrar = '/entrar';
  static const cadastro = '/cadastro';
  static const confirmarEmail = '/confirmar-email';
  static const recuperarSenha = '/recuperar-senha';
  static const novaSenha = '/nova-senha';
  static const pacientes = '/pacientes';
  static const novoPaciente = '/pacientes/novo';
  static String paciente(String id) => '/pacientes/$id';
  static const agenda = '/agenda';
  static const indicadores = '/indicadores';
  static const configuracoes = '/configuracoes';
  static const configuracaoAgenda = '/configuracoes/agenda';
  static const feriados = '/configuracoes/feriados';
  static const bloqueios = '/configuracoes/bloqueios';
  static const novoAgendamento = '/agendamentos/novo';
  static const editarAgendamento = '/agendamentos/:id';
  static String agendamento(String id) => '/agendamentos/$id';

  /// Rotas acessíveis sem login.
  static const publicas = {entrar, cadastro, confirmarEmail, recuperarSenha};
}
