import 'package:flutter/foundation.dart';

import '../../../nucleo/resultado.dart';
import '../../../dados/repositorios/repositorio_paciente.dart';
import '../../../dominio/modelos/paciente.dart';
import '../../comum/notificacao_segura.dart';

/// Estado da lista de pacientes: carregamento, erro, busca e filtro.
class ControladorListaPacientes extends ChangeNotifier with NotificacaoSegura {
  ControladorListaPacientes(this._repositorio);

  final RepositorioPaciente _repositorio;

  List<Paciente> _todos = const [];
  bool _carregando = false;
  bool _carregouUmaVez = false;
  ErroAplicativo? _erro;
  String _busca = '';
  bool _mostrarInativos = false;

  bool get carregando => _carregando;
  ErroAplicativo? get erro => _erro;
  String get busca => _busca;
  bool get mostrarInativos => _mostrarInativos;

  /// A lista já foi obtida ao menos uma vez (erros posteriores, como numa
  /// atualização, não escondem os dados já exibidos).
  bool get carregou => _carregouUmaVez;

  /// Ainda não há dados para mostrar (primeira carga em andamento).
  bool get carregandoInicial => _carregando && !_carregouUmaVez;

  /// Nenhum paciente cadastrado (independente de busca/filtro).
  bool get semCadastros => _carregouUmaVez && _todos.isEmpty;

  int get quantidadeInativos => _todos.where((p) => !p.ativo).length;

  /// Pacientes visíveis conforme o filtro de inativos e a busca por nome,
  /// e-mail ou telefone (ignora acentos, maiúsculas e a máscara).
  List<Paciente> get visiveis => [
    for (final p in _todos)
      if ((_mostrarInativos || p.ativo) && p.correspondeABusca(_busca)) p,
  ];

  Future<void> carregar() async {
    if (_carregando) return;
    _carregando = true;
    _erro = null;
    notificar();

    final resultado = await _repositorio.listar();
    switch (resultado) {
      case Sucesso(:final valor):
        _todos = valor;
        _carregouUmaVez = true;
      case Falha(:final erro):
        _erro = erro;
    }
    _carregando = false;
    notificar();
  }

  void definirBusca(String texto) {
    if (texto == _busca) return;
    _busca = texto;
    notificar();
  }

  void alternarInativos(bool mostrar) {
    _mostrarInativos = mostrar;
    notificar();
  }
}
