// Carwash — lib/telas/tela_colaborador.dart
// Área do colaborador: busca a lavagem pelo código e atualiza o andamento (Iniciando, Em Lavagem, Com Problema, Concluído).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../comprovante_pdf.dart';
import '../eventos.dart';
import '../interface.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

const _passos = [
  ('Iniciando', 'Iniciando a lavagem', 'Cliente no local · lavagem começando', 'info'),
  ('Em Lavagem', 'Lavagem em execução', 'Veículo sendo lavado agora', 'info'),
  ('Com Problema', 'Houve algum problema na lavagem', 'Descreva o que aconteceu', 'bad'),
  ('Concluído', 'Lavagem concluída', 'Veículo pronto para entrega', 'ok'),
];

class _Maiusculas extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue o, TextEditingValue n) => n.copyWith(text: n.text.toUpperCase());
}

class TelaColaborador extends StatefulWidget {
  const TelaColaborador({super.key});
  @override
  State<TelaColaborador> createState() => _TelaColaboradorState();
}

class _TelaColaboradorState extends State<TelaColaborador> {
  late final _code = TextEditingController(text: S.staff.code);
  late final _ptxt = TextEditingController(text: S.staff.ptxt);
  final _fnProb = FocusNode();
  String? _erroCode, _erroProb;

  @override
  void dispose() {
    _code.dispose();
    _ptxt.dispose();
    _fnProb.dispose();
    super.dispose();
  }

  void _buscar() {
    final raw = _code.text, st = S.staff;
    st
      ..code = raw
      ..prob = false
      ..ptxt = '';
    _ptxt.clear();
    if (raw.trim().isEmpty) {
      st.id = null;
      setState(() => _erroCode = 'Digite o código da lavagem.');
      return;
    }
    final b = findBooking(raw);
    if (b == null) {
      st.id = null;
      setState(() => _erroCode = 'Código não encontrado. Confira e tente de novo.');
      return;
    }
    st
      ..id = b.id
      ..code = b.code;
    _code.text = b.code;
    setState(() => _erroCode = null);
  }

  void _status(String novo) {
    final b = D.bookingById(S.staff.id);
    if (b == null || b.status == 'Cancelado') return;
    if (b.status == novo) {
      toast('Esse já é o status atual');
      return;
    }
    setStatus(b, novo, '', S.staffName);
    S.staff
      ..prob = false
      ..ptxt = '';
    _ptxt.clear();
    save();
    render();
    toast('Status atualizado: $novo — o painel do admin já foi atualizado');
  }

  void _problema() {
    final txt = _ptxt.text.trim();
    if (txt.length < 5) {
      setState(() => _erroProb = 'Descreva o problema (mínimo 5 letras).');
      return;
    }
    final b = D.bookingById(S.staff.id);
    if (b == null) return;
    setStatus(b, 'Com Problema', txt, S.staffName);
    S.staff
      ..prob = false
      ..ptxt = '';
    _ptxt.clear();
    save();
    render();
    toast('Problema registrado e enviado ao administrador');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, st = S.staff;
    final b = st.id == null ? null : D.bookingById(st.id);
    final topo = <Widget>[
      Voltar(onTap: exitStaff),
      const H1('Área do colaborador'),
      Sub(
        null,
        child: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Olá, '),
              TextSpan(
                text: S.staffName,
                style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
              ),
              const TextSpan(text: '. Digite o código da lavagem para ver o pedido e atualizar o andamento.'),
            ],
          ),
        ),
      ),
      Cartao(
        child: Pilha(
          children: [
            Campo(
              label: 'Código da lavagem',
              controller: _code,
              placeholder: 'CW-XXXXX',
              capitalizacao: TextCapitalization.characters,
              formatos: [_Maiusculas()],
              erro: _erroCode,
              onChanged: (_) => setState(() => _erroCode = null),
              onSubmitted: (_) => _buscar(),
            ),
            Botao('Buscar lavagem', onTap: _buscar),
          ],
        ),
      ),
    ];
    if (b == null) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: topo);
    final v = vehById(b.vehicleId), sv = svcById(b.serviceId), u = userById(b.userId), cancelado = b.status == 'Cancelado';
    final social = u != null && u.useSocial && u.socialName.isNotEmpty;
    final cls = stCls(b.status);
    final log = b.log.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...topo,
        if (cancelado) const Faixa('Agendamento cancelado — não iniciar a lavagem.', ruim: true),
        if (!cancelado && b.date != todayKey()) Faixa('Atenção: este agendamento é para ${brDate(b.date)}, não para hoje.'),
        Cartao(
          margin: const EdgeInsets.only(top: 14),
          child: Resumo([
            ItemResumo('Código', null, valorWidget: Codigo(b.code)),
            ItemResumo(
              'Status atual',
              null,
              valorWidget: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: c.st(cls), width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                  color: c.surface,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    b.status,
                    style: TextStyle(color: c.st(cls), fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
            ),
            ItemResumo(
              'Cliente',
              null,
              valorWidget: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: dispName(u)),
                    if (social)
                      TextSpan(
                        text: ' (nome social)',
                        style: TextStyle(color: c.muted, fontSize: 13, fontWeight: FontWeight.w400),
                      ),
                  ],
                ),
                textAlign: TextAlign.right,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: c.text),
              ),
            ),
            if (social) ItemResumo('Nome no cadastro', u.name),
            ItemResumo('Celular', u?.phone ?? '—'),
            ItemResumo('E-mail', u?.email ?? '—'),
            ItemResumo('Veículo', v == null ? '—' : '${v.model} · ${v.color}'),
            ItemResumo('Placa', null, valorWidget: v == null ? const Text('—') : Placa(v.plate)),
            ItemResumo('Serviço', sv?.name ?? '—'),
            ItemResumo('Unidade', b.unit),
            ItemResumo('Data e hora', '${wkShort(b.date)}, ${brDate(b.date)} · ${b.time}'),
            ItemResumo('Colaborador de preferência', b.pref.isNotEmpty ? b.pref : 'Sem preferência'),
            if (b.staff != null) ItemResumo('Atendido por', b.staff),
            ItemResumo('Pagamento', payFull(b)),
            ItemResumo('Situação', payState(b)),
            ItemResumo('Total', money(b.price), total: true),
          ]),
        ),
        if (u != null && digits(u.phone).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Linha2(
              Botao.outline('Ligar para o cliente', onTap: () => abrirLink('tel:+55${digits(u.phone)}'), fontSize: 15),
              Botao.outline('Abrir WhatsApp', onTap: () => abrirLink('https://wa.me/55${digits(u.phone)}'), fontSize: 15),
            ),
          ),
        _CaixaObs(b.obs),
        if ((b.problem ?? '').isNotEmpty && b.status == 'Com Problema') Faixa('Problema registrado: ${b.problem}', ruim: true),
        if (b.pay == 'pix' && !b.paid && !cancelado) ...[
          const Faixa('Pix ainda não confirmado. Confira no app do banco.'),
          const SizedBox(height: 10),
          Botao('Confirmar recebimento do Pix · ${money(b.price)}', onTap: () => confirmPix(b.id, S.staffName)),
        ],
        if (b.pay == 'local' && !b.paid && !cancelado)
          Faixa(
            'Pagamento no local: receber ${money(b.price)} em dinheiro ou cartão. Ao concluir a lavagem ele é registrado como recebido.',
          ),
        const H2('Andamento da lavagem', margin: EdgeInsets.only(top: 22, bottom: 4)),
        const SizedBox(height: 10),
        for (final p in _passos)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _BotaoStatus(
              titulo: p.$2,
              detalhe: b.status == p.$1 ? 'Status atual' : p.$3,
              cls: p.$4,
              atual: b.status == p.$1,
              onTap: cancelado
                  ? null
                  : () {
                      if (p.$1 == 'Com Problema') {
                        setState(() {
                          st.prob = !st.prob;
                          _erroProb = null;
                        });
                        if (st.prob) WidgetsBinding.instance.addPostFrameCallback((_) => _fnProb.requestFocus());
                      } else {
                        _status(p.$1);
                      }
                    },
            ),
          ),
        if (st.prob && !cancelado)
          Cartao(
            margin: const EdgeInsets.only(top: 2),
            child: Pilha(
              children: [
                Campo(
                  label: 'O que aconteceu?',
                  controller: _ptxt,
                  focusNode: _fnProb,
                  multilinha: true,
                  maxLength: 300,
                  placeholder: 'Ex.: risco antigo na porta traseira; cliente avisado.',
                  hint: 'Detalhe o problema. O administrador verá este texto em tempo real.',
                  erro: _erroProb,
                  onChanged: (t) => setState(() {
                    st.ptxt = t;
                    _erroProb = null;
                  }),
                ),
                Linha2(
                  Botao.ghost('Cancelar', onTap: () => setState(() => st.prob = false)),
                  Botao('Registrar problema', onTap: _problema, fontSize: 15),
                ),
              ],
            ),
          ),
        const H2('Histórico', margin: EdgeInsets.only(top: 22)),
        const SizedBox(height: 0),
        if (log.isEmpty) Text('Sem registros ainda.', style: TextStyle(color: c.muted, fontSize: 13.5)),
        for (final l in log)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${fmtDT(l.at).replaceFirst(' às ', ' · ')}  ',
                    style: TextStyle(color: c.muted, fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: l.st,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' · ${l.by}${l.note.isNotEmpty ? ' — ${l.note}' : ''}'),
                ],
              ),
              style: TextStyle(fontSize: 13.5, color: c.text),
            ),
          ),
        const SizedBox(height: 10),
        Botao.ghost('Baixar comprovante em PDF', icone: 'doc', onTap: () => downloadReceipt(b)),
      ],
    );
  }
}

class _CaixaObs extends StatelessWidget {
  final String obs;
  const _CaixaObs(this.obs);
  @override
  Widget build(BuildContext context) {
    final c = context.c, tem = obs.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tem ? c.warnSoft : c.surface2,
        border: Border.all(color: tem ? c.warn : c.borderStrong, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'OBSERVAÇÕES DO CLIENTE',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: .4, color: tem ? c.warn : c.muted),
          ),
          const SizedBox(height: 4),
          Text(tem ? obs : 'Nenhuma observação.', style: TextStyle(fontSize: 15, color: c.text)),
        ],
      ),
    );
  }
}

class _BotaoStatus extends StatelessWidget {
  final String titulo, detalhe, cls;
  final bool atual;
  final VoidCallback? onTap;
  const _BotaoStatus({required this.titulo, required this.detalhe, required this.cls, required this.atual, this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: atual ? [BoxShadow(color: c.ring, spreadRadius: 3)] : null,
        ),
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: atual ? c.primary : c.borderStrong, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(color: c.st(cls), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
                          ),
                          Text(
                            detalhe,
                            style: TextStyle(fontSize: 12.5, color: c.muted, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
