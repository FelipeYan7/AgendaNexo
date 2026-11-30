/// Categorias de erro que a interface sabe tratar de forma específica.
enum TipoErro {
  semConexao,
  credenciaisInvalidas,
  emailNaoConfirmado,
  senhaFraca,
  codigoInvalido,
  limiteExcedido,

  /// Dados recusados pelas regras do banco (constraints/triggers).
  dadosInvalidos,

  /// Registro inexistente ou fora do alcance do usuário (RLS).
  naoEncontrado,

  /// Registro referenciado por outro (ex.: paciente com agendamentos).
  emUso,

  /// Operação negada pelas permissões do banco.
  semPermissao,

  /// Sessão expirada ou ausente.
  sessaoExpirada,
  desconhecido,
}

/// Erro já traduzido para o usuário. Nunca contém dados pessoais nem
/// detalhes técnicos sensíveis.
class ErroAplicativo {
  const ErroAplicativo(this.tipo, this.mensagem);

  final TipoErro tipo;
  final String mensagem;

  @override
  String toString() => 'ErroAplicativo($tipo)';
}

/// Resultado de uma operação que pode falhar, sem uso de exceções na UI.
sealed class Resultado<T> {
  const Resultado();

  const factory Resultado.ok(T valor) = Sucesso<T>;
  const factory Resultado.erro(ErroAplicativo erro) = Falha<T>;
}

final class Sucesso<T> extends Resultado<T> {
  const Sucesso(this.valor);
  final T valor;
}

final class Falha<T> extends Resultado<T> {
  const Falha(this.erro);
  final ErroAplicativo erro;
}
