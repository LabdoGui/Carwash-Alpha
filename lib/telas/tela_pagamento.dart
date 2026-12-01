// Carwash — lib/telas/tela_pagamento.dart
// TELA 06 — Finalizar agendamento (resumo, colaborador de preferência e forma de pagamento)
// e TELA 06A — Pix (QR Code, Copia e Cola e prazo de 15 minutos).
import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../banco_local.dart';
import '../config.dart';
import '../icones.dart';
import '../interface.dart';
import '../navegacao.dart';
import '../pix.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

/// Resumo do pedido (usado no checkout).
Widget resumoPedido() {
  final d = S.draft, v = vehById(d.vehicleId), s = svcById(d.serviceId);
  return Cartao(
    child: Resumo([
      ItemResumo('Veículo', v == null ? '—' : '${v.model} · ${v.plate}'),
      ItemResumo('Serviço', s?.name ?? '—'),
      if (d.obs.trim().isNotEmpty) ItemResumo('Observações', d.obs.trim()),
      ItemResumo('Unidade', d.unit),
      ItemResumo('Data e hora', d.date == null ? '—' : '${wkShort(d.date!)}, ${brDate(d.date!)} · ${d.time ?? ''}'),
      ItemResumo('Colaborador de preferência', d.pref.isNotEmpty ? d.pref : 'Sem preferência'),
      ItemResumo('Total', money(s?.price ?? 0), total: true),
    ]),
  );
}

class TelaCheckout extends StatelessWidget {
  const TelaCheckout({super.key});
  @override
  Widget build(BuildContext context) {
    final pref = S.draft.pref;
    void selPay(String p) {
      S.draft.pay = p;
      if (p == 'pix') {
        go('pix');
      } else if (createBooking('local', false) != null) {
        go('confirm');
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Etapas(4),
        const Voltar(to: 'time'),
        const H1('Finalizar agendamento'),
        const Sub('Revise o pedido, escolha o colaborador de preferência e a forma de pagamento.'),
        resumoPedido(),
        const H2('Tem preferência por algum colaborador?', margin: EdgeInsets.only(top: 20, bottom: 4)),
        const SizedBox(height: 8),
        Pilulas(
          children: [
            for (final n in staff)
              Pilula(
                n,
                sel: pref == n,
                onTap: () {
                  S.draft.pref = n;
                  render();
                },
              ),
            Pilula(
              'Não faço questão de nenhum colaborador',
              sel: pref.isEmpty,
              onTap: () {
                S.draft.pref = '';
                render();
              },
            ),
          ],
        ),
        const Aviso(
          'A preferência é só um pedido: não garantimos que você será atendido(a) por esse colaborador, pois depende de quem estiver disponível no horário.',
        ),
        const H2('Forma de pagamento'),
        Opcao(
          icone: 'pix',
          titulo: 'Pix',
          descricao: 'Toque para gerar o QR Code e o Copia e Cola',
          chev: true,
          onTap: () => selPay('pix'),
        ),
        Opcao(
          margin: const EdgeInsets.only(top: 10),
          icone: 'cash',
          titulo: 'Pagar no local',
          descricao: 'Esse pagamento pode ser realizado em dinheiro ou cartão no local',
          chev: true,
          onTap: () => selPay('local'),
        ),
      ],
    );
  }
}

class TelaPix extends StatefulWidget {
  const TelaPix({super.key});
  @override
  State<TelaPix> createState() => _TelaPixState();
}

class _TelaPixState extends State<TelaPix> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _novo(force: false);
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _novo({bool force = true}) {
    final s = svcById(S.draft.serviceId);
    if (s == null) return;
    if (force || S.pix == null) {
      final txid = 'CW${randomBase36(10).toUpperCase()}';
      S.pix = EstadoPix(txid, pixPayload(s.price, txid), agora() + pixMinutes * 60000, pixMinutes * 60000);
    }
  }

  Future<void> _copiar() async {
    final p = S.pix;
    if (p == null) return;
    try {
      await Clipboard.setData(ClipboardData(text: p.payload));
      toast('Código Pix copiado');
    } catch (_) {
      toast('Selecione e copie o código manualmente');
    }
  }

  void _pagar() {
    final p = S.pix;
    if (p == null) return;
    if (p.expires <= agora()) {
      toast('Este Pix expirou. Gere um novo código.');
      return;
    }
    if (createBooking('pix', pixDemo, pixTxid: p.txid) != null) go('confirm');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, s = svcById(S.draft.serviceId), p = S.pix;
    if (s == null || p == null) return const SizedBox.shrink();
    final left = (p.expires - agora()).clamp(0, p.total), seg = (left / 1000).ceil(), exp = left <= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Voltar(to: 'checkout'),
        const H1('Pix Instantâneo'),
        const Sub('Escaneie o QR Code no app do seu banco ou use o Copia e Cola.'),
        Cartao(
          child: Column(
            children: [
              Text('Valor a pagar', style: muted(context)),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  money(s.price),
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.6, color: c.text),
                ),
              ),
              Semantics(
                label: 'QR Code do Pix',
                image: true,
                child: Container(
                  width: 224,
                  height: 224,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: c.border),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Opacity(
                    opacity: exp ? .15 : 1,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: exp ? 2 : 0, sigmaY: exp ? 2 : 0),
                      child: QrImageView(
                        data: p.payload,
                        padding: const EdgeInsets.all(14),
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF0F172A)),
                        dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF0F172A)),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Ic('clock', size: 18, color: c.link),
                    const SizedBox(width: 8),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Expira em '),
                          TextSpan(
                            text: exp ? 'expirado' : '${pad(seg ~/ 60)}:${pad(seg % 60)}',
                            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                          ),
                        ],
                      ),
                      style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
                    ),
                  ],
                ),
              ),
              Barra(left / p.total),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Cartao(
          child: Pilha(
            children: [
              Text(
                'Pix Copia e Cola',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.text),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 104),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: c.surface2,
                  border: Border.all(color: c.borderStrong, width: 1.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  p.payload,
                  style: TextStyle(fontFamily: 'JetBrainsMono', fontFamilyFallback: fonteMono, fontSize: 12, color: c.text, height: 1.4),
                ),
              ),
              Botao.outline('Copiar código', icone: 'copy', onTap: _copiar),
            ],
          ),
        ),
        Aviso(
          pixDemo
              ? 'Ambiente de demonstração: o código usa uma chave fictícia e nenhuma cobrança real é feita. Use o botão abaixo para simular a confirmação do pagamento.'
              : 'Pague no app do seu banco (o valor já vem no código). Depois toque em “Já fiz o pagamento”: a equipe confirma o recebimento na unidade.',
          margin: const EdgeInsets.symmetric(vertical: 14),
        ),
        if (!exp) Botao(pixDemo ? 'Simular pagamento aprovado' : 'Já fiz o pagamento', onTap: _pagar),
        if (exp)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Botao.ghost(
              'Gerar novo código Pix',
              onTap: () {
                _novo();
                holdSlot();
                setState(() {});
                render();
              },
            ),
          ),
      ],
    );
  }
}
