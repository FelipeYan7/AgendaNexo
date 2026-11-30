import 'package:material_ui/material_ui.dart';

import '../../../dominio/modelos/agendamento.dart';
import '../../../nucleo/formatadores.dart';
import '../../comum/componentes/dialogo_confirmacao.dart';

/// Confirmação obrigatória antes de excluir um agendamento (RF12).
Future<bool> confirmarExclusao(BuildContext context, Agendamento a) =>
    confirmarAcao(
      context,
      titulo: 'Excluir agendamento?',
      mensagem:
          'O atendimento de ${a.paciente?.nome ?? 'paciente'} em '
          '${Formatadores.data(a.inicio)}, '
          '${Formatadores.intervalo(a.inicio, a.fim)}, será excluído. '
          'Para manter o histórico, prefira alterar a situação para '
          '"Cancelado".',
      acao: 'Excluir',
      destrutiva: true,
    );
