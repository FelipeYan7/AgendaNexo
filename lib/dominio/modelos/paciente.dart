import '../../nucleo/formatadores.dart';

/// Paciente do psicólogo logado. Cadastro mínimo de contato: o app NÃO
/// guarda informações clínicas.
class Paciente {
  const Paciente({
    required this.id,
    required this.nome,
    required this.telefone,
    this.email,
    this.ativo = true,
  });

  final String id;
  final String nome;

  /// Somente dígitos, com DDD (10 ou 11).
  final String telefone;
  final String? email;

  /// Pacientes inativos somem das listas de escolha, mas o histórico de
  /// agendamentos é preservado.
  final bool ativo;

  /// Colunas lidas do banco (nunca `select *`, para não trazer campos
  /// desnecessários).
  static const colunas = 'id, nome, telefone, email, ativo';

  factory Paciente.deMapa(Map<String, dynamic> mapa) => Paciente(
    id: mapa['id'] as String,
    nome: mapa['nome'] as String,
    telefone: mapa['telefone'] as String,
    email: mapa['email'] as String?,
    ativo: mapa['ativo'] as bool,
  );

  Paciente copiarCom({String? nome, String? telefone, bool? ativo}) => Paciente(
    id: id,
    nome: nome ?? this.nome,
    telefone: telefone ?? this.telefone,
    email: email,
    ativo: ativo ?? this.ativo,
  );

  @override
  bool operator ==(Object other) =>
      other is Paciente &&
      other.id == id &&
      other.nome == nome &&
      other.telefone == telefone &&
      other.email == email &&
      other.ativo == ativo;

  @override
  int get hashCode => Object.hash(id, nome, telefone, email, ativo);

  /// Regra de busca usada em todas as listas de pacientes: por nome (sem
  /// diferenciar acentos e maiúsculas), por e-mail ou por telefone (a partir
  /// de 3 dígitos, ignorando a máscara). Busca vazia corresponde a todos.
  bool correspondeABusca(String busca) {
    final termo = Formatadores.normalizarBusca(busca);
    if (termo.isEmpty) return true;
    final digitos = Formatadores.apenasDigitos(busca);
    return Formatadores.normalizarBusca(nome).contains(termo) ||
        (email?.contains(termo) ?? false) ||
        (digitos.length >= 3 && telefone.contains(digitos));
  }
}

/// Dados editáveis de um paciente, já normalizados para o formato do banco.
class DadosPaciente {
  DadosPaciente({required String nome, required String telefone, String? email})
    : nome = nome.trim().replaceAll(RegExp(r'\s+'), ' '),
      telefone = Formatadores.apenasDigitos(telefone),
      email = (email == null || email.trim().isEmpty)
          ? null
          : email.trim().toLowerCase();

  final String nome;
  final String telefone;
  final String? email;

  Map<String, dynamic> paraMapa() => {
    'nome': nome,
    'telefone': telefone,
    'email': email,
  };
}
