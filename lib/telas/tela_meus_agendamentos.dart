// Carwash — lib/telas/tela_meus_agendamentos.dart
// TELA 02C — Meus agendamentos: status ao vivo, cancelar, reagendar, estorno, reclamação, Fale conosco e comprovante.
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../comprovante_pdf.dart';
import '../eventos.dart';
import '../interface.dart';
import '../janelas.dart';
import '../modelos.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

class TelaMeusAgendamentos extends StatelessWidget {
  const TelaMeusAgendamentos({super.key});
  @override
  Widget build(BuildContext context) {
    final all = D.bookings.where((b) => b.userId == S.userId).toList();
    final act = all.where((b) => !['Concluído', 'Cancelado'].contains(b.status)).toList()
      ..sort((a, b) => (a.date + a.time).compareTo(b.date + b.time));
    final old = all.where((b) => ['Concluído', 'Cancelado'].contains(b.status)).toList()
      ..sort((a, b) => (b.date + b.time).compareTo(a.date + a.time));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Voltar(to: 'home'),
        const H1('Meus agendamentos'),
        const Sub(
          null,
          child: Align(alignment: Alignment.centerLeft, child: AoVivo(Text('Status ao vivo'))),
        ),
        if (all.isEmpty)
          Cartao(
            child: Column(
              children: [
                const Text('Você ainda não tem agendamentos.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Botao('Realizar um agendamento', onTap: startBooking),
              ],
            ),
          ),
        if (act.isNotEmpty) ...[
          const H2('Em andamento e próximos', margin: EdgeInsets.only(top: 4)),
          for (final b in act) CartaoAgendamento(b),
        ],
        if (old.isNotEmpty) ...[const H2('Histórico', margin: EdgeInsets.only(top: 22)), for (final b in old) CartaoAgendamento(b)],
      ],
    );
  }
}

class CartaoAgendamento extends StatelessWidget {
  final Agendamento b;
  const CartaoAgendamento(this.b, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final v = vehById(b.vehicleId), sv = svcById(b.serviceId);
    final reqs = D.requests.where((r) => r.bookingId == b.id).toList()..sort((x, y) => y.at - x.at);
    final hl = inWindow(b), canChange = b.status == 'Aguardando', hasRefund = reqs.any((r) => r.type == 'Estorno');
    final who = ['Iniciando', 'Em Lavagem', 'Com Problema', 'Concluído'].contains(b.status) && b.staff != null
        ? b.staff!
        : b.pref.isNotEmpty
        ? b.pref
        : 'Sem preferência de colaborador';
    final botoes = <(Widget, bool)>[
      if (canChange)
        (
          Botao.outline(
            'Reagendar',
            onTap: () => reschedule(b.id),
            minHeight: 44,
            fontSize: 14,
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          false,
        ),
      if (canChange)
        (
          Botao.outline(
            'Cancelar',
            onTap: () => abrirSolicitacao(b.id, 'Cancelamento'),
            minHeight: 44,
            fontSize: 14,
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          false,
        ),
      (
        hl
            ? Botao(
                'Fale conosco',
                icone: 'mail',
                onTap: () => abrirSolicitacao(b.id, 'Fale conosco'),
                minHeight: 44,
                fontSize: 14,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              )
            : Botao.outline(
                'Fale conosco',
                icone: 'mail',
                onTap: () => abrirSolicitacao(b.id, 'Fale conosco'),
                minHeight: 44,
                fontSize: 14,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
        !canChange,
      ),
      (
        Botao.ghost(
          'Reclamação',
          onTap: () => abrirSolicitacao(b.id, 'Reclamação'),
          minHeight: 44,
          fontSize: 14,
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        false,
      ),
      if (b.paid && b.pay == 'pix' && !hasRefund && b.status != 'Concluído')
        (
          Botao.ghost(
            'Solicitar estorno',
            onTap: () => abrirSolicitacao(b.id, 'Estorno'),
            minHeight: 44,
            fontSize: 14,
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          false,
        ),
      (
        Botao.ghost(
          'Comprovante',
          icone: 'doc',
          onTap: () => downloadReceipt(b),
          minHeight: 44,
          fontSize: 14,
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        false,
      ),
    ];
    // grade de 2 colunas; "full" ocupa a linha inteira
    final linhas = <Widget>[];
    Widget? pendente;
    for (final (w, full) in botoes) {
      if (full) {
        if (pendente != null) {
          linhas.add(
            Row(
              children: [
                Expanded(child: pendente),
                const SizedBox(width: 8),
                const Expanded(child: SizedBox()),
              ],
            ),
          );
          pendente = null;
        }
        linhas.add(w);
      } else if (pendente == null) {
        pendente = w;
      } else {
        linhas.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: pendente),
              const SizedBox(width: 8),
              Expanded(child: w),
            ],
          ),
        );
        pendente = null;
      }
    }
    if (pendente != null) {
      linhas.add(
        Row(
          children: [
            Expanded(child: pendente),
            const SizedBox(width: 8),
            const Expanded(child: SizedBox()),
          ],
        ),
      );
    }
    return Semantics(
      label: 'Agendamento ${b.code}',
      container: true,
      child: Cartao(
        margin: const EdgeInsets.only(top: 14),
        destaque: hl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [Codigo(b.code), const Spacer(), Selo(b.status, stCls(b.status))]),
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 12),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: statusMsg[b.status] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (b.status == 'Com Problema' && (b.problem ?? '').isNotEmpty)
                      TextSpan(
                        text: '\n${b.problem}',
                        style: TextStyle(color: c.muted),
                      ),
                  ],
                ),
                style: TextStyle(fontSize: 14.5, color: c.text),
              ),
            ),
            Resumo([
              ItemResumo('Veículo', v == null ? '—' : '${v.model} · ${v.plate}'),
              ItemResumo('Serviço', sv?.name ?? '—'),
              ItemResumo('Unidade', b.unit),
              ItemResumo('Data e hora', '${wkShort(b.date)}, ${brDate(b.date)} · ${b.time}'),
              ItemResumo('Colaborador', who),
              ItemResumo('Pagamento', '${payLabel(b)} · ${payShort(b)}'),
              ItemResumo('Total', money(b.price), total: true),
            ]),
            const SizedBox(height: 14),
            for (var i = 0; i < linhas.length; i++) ...[if (i > 0) const SizedBox(height: 8), linhas[i]],
            if (hl && b.status == 'Aguardando')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('É a hora do seu agendamento. Precisando, use o “Fale conosco”.', style: muted(context)),
              ),
            if (reqs.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LinhaTracejada(),
                    const SizedBox(height: 10),
                    Text(
                      'Solicitações deste agendamento',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.text),
                    ),
                    for (final r in reqs)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Etiqueta(r.type),
                                Etiqueta(r.status, cor: r.status == 'Concluída' ? c.ok : c.warn),
                                Text(fmtDT(r.at).replaceFirst(' às ', ' · '), style: muted(context)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(r.text, style: TextStyle(fontSize: 13, color: c.text)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
