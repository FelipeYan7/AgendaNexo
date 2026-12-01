import 'package:go_router/go_router.dart';

import '../dados/repositorios/repositorio_autenticacao.dart';
import '../apresentacao/autenticacao/tela_cadastro.dart';
import '../apresentacao/configuracoes/tela_bloqueios.dart';
import '../apresentacao/configuracoes/tela_configuracao_agenda.dart';
import '../apresentacao/configuracoes/tela_configuracoes.dart';
import '../apresentacao/configuracoes/tela_feriados.dart';
import '../apresentacao/autenticacao/tela_confirmacao_email.dart';
import '../apresentacao/autenticacao/tela_login.dart';
import '../apresentacao/autenticacao/tela_nova_senha.dart';
import '../apresentacao/autenticacao/tela_recuperacao_senha.dart';
import '../dominio/modelos/agendamento.dart';
import '../dominio/modelos/paciente.dart';
import '../apresentacao/agendamentos/tela_agenda.dart';
import '../apresentacao/agendamentos/tela_formulario_agendamento.dart';
import '../apresentacao/indicadores/tela_indicadores.dart';
import '../apresentacao/inicio/tela_inicio.dart';
import '../apresentacao/pacientes/tela_formulario_paciente.dart';
import '../apresentacao/pacientes/tela_pacientes.dart';
import 'rotas.dart';

/// Decide para onde o usuário deve ir conforme o estado de autenticação.
/// Função pura para facilitar os testes.
String? redirecionar({
  required bool autenticado,
  required bool aguardandoNovaSenha,
  required String destino,
}) {
  if (aguardandoNovaSenha) {
    return destino == Rotas.novaSenha ? null : Rotas.novaSenha;
  }
  final publica = Rotas.publicas.contains(destino);
  if (!autenticado) return publica ? null : Rotas.entrar;
  if (publica || destino == Rotas.novaSenha) return Rotas.inicio;
  return null;
}

GoRouter criarRoteador(RepositorioAutenticacao autenticacao) {
  return GoRouter(
    initialLocation: Rotas.inicio,
    refreshListenable: autenticacao,
    redirect: (context, state) => redirecionar(
      autenticado: autenticacao.autenticado,
      aguardandoNovaSenha: autenticacao.aguardandoNovaSenha,
      destino: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: Rotas.inicio, builder: (_, _) => const TelaInicio()),
      GoRoute(path: Rotas.entrar, builder: (_, _) => const TelaLogin()),
      GoRoute(path: Rotas.cadastro, builder: (_, _) => const TelaCadastro()),
      GoRoute(
        path: Rotas.confirmarEmail,
        builder: (_, state) =>
            TelaConfirmacaoEmail(email: state.extra as String?),
      ),
      GoRoute(
        path: Rotas.recuperarSenha,
        builder: (_, _) => const TelaRecuperacaoSenha(),
      ),
      GoRoute(path: Rotas.novaSenha, builder: (_, _) => const TelaNovaSenha()),
      GoRoute(
        path: Rotas.pacientes,
        builder: (_, _) => const TelaPacientes(),
        routes: [
          // 'novo' vem antes de ':id' para não ser lido como um id.
          GoRoute(
            path: 'novo',
            builder: (_, _) => const TelaFormularioPaciente(),
          ),
          GoRoute(
            path: ':id',
            // O paciente chega pronto pela lista; se a página for aberta
            // direto pelo endereço (web), o formulário busca pelo id.
            builder: (_, state) => TelaFormularioPaciente(
              pacienteId: state.pathParameters['id'],
              inicial: state.extra is Paciente ? state.extra as Paciente : null,
            ),
          ),
        ],
      ),
      GoRoute(path: Rotas.agenda, builder: (_, _) => const TelaAgenda()),
      GoRoute(
        path: Rotas.indicadores,
        builder: (_, _) => const TelaIndicadores(),
      ),
      GoRoute(
        path: Rotas.configuracoes,
        builder: (_, _) => const TelaConfiguracoes(),
        routes: [
          GoRoute(
            path: 'agenda',
            builder: (_, _) => const TelaConfiguracaoAgenda(),
          ),
          GoRoute(path: 'feriados', builder: (_, _) => const TelaFeriados()),
          GoRoute(path: 'bloqueios', builder: (_, _) => const TelaBloqueios()),
        ],
      ),
      GoRoute(
        path: Rotas.novoAgendamento,
        // A agenda envia o dia selecionado para já vir preenchido.
        builder: (_, state) => TelaFormularioAgendamento(
          diaInicial: state.extra is DateTime ? state.extra as DateTime : null,
        ),
      ),
      GoRoute(
        path: Rotas.editarAgendamento,
        builder: (_, state) => TelaFormularioAgendamento(
          agendamentoId: state.pathParameters['id'],
          inicial: state.extra is Agendamento
              ? state.extra as Agendamento
              : null,
        ),
      ),
    ],
  );
}
