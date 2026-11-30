import 'package:material_ui/material_ui.dart';

import '../../../nucleo/formatadores.dart';
import '../../../nucleo/tema/cores_aplicativo.dart';
import '../../../nucleo/tema/espacos.dart';
import '../../../dominio/modelos/agendamento.dart';

enum AcaoItem { editar, excluir }

/// Cartão de um agendamento na agenda: horário, paciente, situação e
/// estado de sincronização com o Google Calendar.
class ItemAgendamento extends StatelessWidget {
  const ItemAgendamento({
    super.key,
    required this.agendamento,
    required this.aoEscolher,
  });

  final Agendamento agendamento;
  final ValueChanged<AcaoItem> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final a = agendamento;
    final textos = Theme.of(context).textTheme;
    final ativo = a.status == StatusAgendamento.agendado;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: Espacos.md,
        vertical: Espacos.xs,
      ),
      child: ListTile(
        onTap: () => aoEscolher(AcaoItem.editar),
        contentPadding: const EdgeInsets.only(
          left: Espacos.md,
          right: Espacos.xs,
        ),
        title: Text(
          a.paciente?.nome ?? 'Paciente',
          style: TextStyle(
            decoration: a.status == StatusAgendamento.cancelado
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: Espacos.xs),
          child: Wrap(
            spacing: Espacos.sm,
            runSpacing: Espacos.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                Formatadores.intervalo(a.inicio, a.fim),
                style: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (!ativo) _EtiquetaStatus(a.status),
              IndicadorSincronizacao(a.sincStatus),
            ],
          ),
        ),
        trailing: PopupMenuButton<AcaoItem>(
          tooltip: 'Ações do agendamento',
          onSelected: aoEscolher,
          itemBuilder: (_) => const [
            PopupMenuItem(value: AcaoItem.editar, child: Text('Editar')),
            PopupMenuItem(value: AcaoItem.excluir, child: Text('Excluir')),
          ],
        ),
      ),
    );
  }
}

class _EtiquetaStatus extends StatelessWidget {
  const _EtiquetaStatus(this.status);

  final StatusAgendamento status;

  @override
  Widget build(BuildContext context) {
    final cor = switch (status) {
      StatusAgendamento.realizado => CoresAplicativo.sucesso,
      StatusAgendamento.falta => CoresAplicativo.alerta,
      StatusAgendamento.cancelado => CoresAplicativo.textoSecundario,
      StatusAgendamento.agendado => CoresAplicativo.primaria,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espacos.sm, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Raios.sm),
      ),
      child: Text(
        status.rotulo,
        style: TextStyle(color: cor, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Estado da cópia no Google Calendar. Nada é exibido enquanto a
/// integração não estiver conectada.
class IndicadorSincronizacao extends StatelessWidget {
  const IndicadorSincronizacao(this.status, {super.key});

  final StatusSincronizacao status;

  @override
  Widget build(BuildContext context) {
    final (icone, cor, texto) = switch (status) {
      StatusSincronizacao.sincronizado => (
        Icons.cloud_done_outlined,
        CoresAplicativo.sucesso,
        'Sincronizado com o Google Agenda',
      ),
      StatusSincronizacao.pendente => (
        Icons.cloud_upload_outlined,
        CoresAplicativo.textoSecundario,
        'Sincronização pendente',
      ),
      StatusSincronizacao.erro => (
        Icons.cloud_off_outlined,
        CoresAplicativo.erro,
        'Erro ao sincronizar com o Google Agenda',
      ),
      StatusSincronizacao.desativada => (null, null, null),
    };
    if (icone == null) return const SizedBox.shrink();
    return Tooltip(
      message: texto,
      child: Icon(icone, size: 18, color: cor, semanticLabel: texto),
    );
  }
}
