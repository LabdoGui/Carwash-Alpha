// Carwash — lib/telas/tela_confirmacao.dart
// TELA 07 — Agendamento confirmado: código da lavagem, resumo, contatos e comprovante em PDF.
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../comprovante_pdf.dart';
import '../config.dart';
import '../eventos.dart';
import '../icones.dart';
import '../interface.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

class TelaConfirmacao extends StatelessWidget {
  const TelaConfirmacao({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, b = S.last;
    if (b == null) return const SizedBox.shrink();
    final v = vehById(b.vehicleId), sv = svcById(b.serviceId), u = userById(b.userId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Voltar(to: 'home', label: 'Voltar ao início'),
        Center(
          child: Container(
            width: 76,
            height: 76,
            margin: const EdgeInsets.only(top: 4, bottom: 14),
            decoration: BoxDecoration(color: c.okSoft, shape: BoxShape.circle),
            child: Center(child: Ic('check', size: 38, color: c.ok)),
          ),
        ),
        const H1('Agendamento confirmado!', align: TextAlign.center),
        Sub(
          null,
          align: TextAlign.center,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [const Text('Código da lavagem '), Codigo(b.code)],
          ),
        ),
        Cartao(
          child: Resumo([
            ItemResumo('Cliente', dispName(u)),
            ItemResumo('Veículo', v == null ? '—' : '${v.model} · ${v.plate}'),
            ItemResumo('Serviço', sv?.name ?? '—'),
            if (b.obs.isNotEmpty) ItemResumo('Observações', b.obs),
            ItemResumo('Unidade', b.unit),
            ItemResumo('Data e hora', '${wkShort(b.date)}, ${brDate(b.date)} · ${b.time}'),
            ItemResumo('Colaborador de preferência', b.pref.isNotEmpty ? b.pref : 'Sem preferência'),
            ItemResumo('Pagamento', payFull(b)),
            ItemResumo('Situação', payState(b)),
            ItemResumo('Total', money(b.price), total: true),
          ]),
        ),
        if (b.pref.isNotEmpty) Aviso('Pedimos o(a) colaborador(a) ${b.pref}, mas não é garantido que seja ele(a) a atender você.'),
        Cartao(
          margin: const EdgeInsets.only(top: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Seu contato fica salvo no cadastro',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text),
              ),
              const SizedBox(height: 12),
              Resumo([ItemResumo('Celular / WhatsApp', u?.phone ?? ''), ItemResumo('E-mail', u?.email ?? '')]),
              Aviso(
                null,
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Se a equipe precisar falar com você, usará esses contatos. Guarde o código '),
                      TextSpan(
                        text: b.code,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: ': é com ele que o colaborador abre o seu pedido na unidade.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Pilha(
          children: [
            Botao('Ver meus agendamentos', icone: 'cal', onTap: () => go('mybookings')),
            Botao.ghost('Baixar comprovante em PDF', icone: 'doc', onTap: () => downloadReceipt(b)),
            Botao.outline('Novo agendamento', onTap: startBooking),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            Text('Dúvidas? Fale com a Carwash: ', style: muted(context)),
            InkWell(
              onTap: () => abrirLink('mailto:$supportEmail'),
              child: Text(
                supportEmail,
                style: TextStyle(fontSize: 13, color: c.link, decoration: TextDecoration.underline, decorationColor: c.link),
              ),
            ),
          ],
        ),
        if (pixDemo)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Demonstração: nenhuma cobrança real é feita.', textAlign: TextAlign.center, style: muted(context)),
          ),
      ],
    );
  }
}
