// Carwash — lib/comprovante_pdf.dart
// Monta o comprovante em PDF (com o logotipo) direto no app, sem bibliotecas de PDF.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'config.dart';
import 'modelos.dart';
import 'navegacao.dart';
import 'regras_de_negocio.dart';
import 'salvar_arquivo.dart';
import 'utilidades.dart';

/// Texto no formato do PDF (WinAnsi): troca caracteres especiais e protege \ ( ).
String pdfText(Object? x) {
  final s = (x ?? '')
      .toString()
      .replaceAll('—', '\x97')
      .replaceAll('•', '\x95')
      .replaceAll(RegExp('[“”]'), '"')
      .replaceAll(RegExp('[‘’]'), "'")
      .replaceAll(RegExp(r'[^\x00-\xFF]'), '?');
  return s.replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');
}

/// Quebra o texto em linhas de até [n] caracteres.
List<String> wrapTxt(String t, int n) {
  final out = <String>[];
  var l = '';
  for (final x in t.split(' ')) {
    if ('$l $x'.trim().length > n) {
      out.add(l);
      l = x;
    } else {
      l = '$l $x'.trim();
    }
  }
  if (l.isNotEmpty) out.add(l);
  return out;
}

/// Gera o PDF do comprovante. [jpg] é o logotipo (assets/img/logo-comprovante.jpg, 622 x 302).
Uint8List receiptPdf(Agendamento b, Uint8List jpg, {int jpgW = 622, int jpgH = 302}) {
  final v = vehById(b.vehicleId), sv = svcById(b.serviceId), u = userById(b.userId);
  final c = StringBuffer();
  void t(num x, num y, num size, String txt, {bool bold = false, String col = '0.059 0.090 0.165'}) =>
      c.write('BT /${bold ? 'F2' : 'F1'} $size Tf $col rg $x $y Td (${pdfText(txt)}) Tj ET\n');
  void r(num x, num y, num w, num h, String col) => c.write('$col rg $x $y $w $h re f\n');

  r(0, 742, 595, 100, '0.114 0.306 0.847');
  r(30, 750, 176, 86, '1 1 1');
  c.write('q 170 0 0 82.5 33 752 cm /Im1 Do Q\n');
  t(226, 800, 13, 'Qualidade e Brilho Impecável', bold: true, col: '1 1 1');
  t(226, 782, 13, 'para o seu Veículo', bold: true, col: '1 1 1');
  t(40, 702, 20, 'Comprovante de agendamento', bold: true);
  r(40, 636, 240, 50, '0.859 0.918 0.996');
  t(52, 672, 8.5, 'CÓDIGO DA LAVAGEM', bold: true, col: '0.114 0.306 0.847');
  t(52, 646, 24, b.code, bold: true);
  final rows = <(String, String)>[
    ('Cliente', dispName(u)),
    ('Celular (WhatsApp)', u?.phone ?? ''),
    ('E-mail', u?.email ?? ''),
    ('Veículo', v == null ? '—' : '${v.model} · ${v.cat} ${v.sub} · ${v.color}'),
    ('Placa (Mercosul)', v?.plate ?? '—'),
    ('Serviço', sv?.name ?? '—'),
    if (b.obs.isNotEmpty) ('Observações', b.obs),
    ('Colaborador de preferência', b.pref.isNotEmpty ? b.pref : 'Sem preferência'),
    ('Unidade', '${b.unit} · São Paulo/SP'),
    ('Data e hora', '${wkLong(b.date)}, ${brDate(b.date)} às ${b.time}'),
    ('Forma de pagamento', payFull(b)),
  ];
  num y = 606;
  for (final (k, val) in rows) {
    final ls = wrapTxt(val, 58);
    t(40, y, 9.5, k, col: '0.39 0.45 0.55');
    for (var i = 0; i < ls.length; i++) {
      t(200, y - i * 14, 12, ls[i]);
    }
    y -= 14 * (ls.isEmpty ? 0 : ls.length - 1);
    r(40, y - 10, 515, 0.6, '0.89 0.91 0.94');
    y -= 28;
  }
  y -= 2;
  if (b.paid) {
    r(40, y - 40, 515, 50, '0.863 0.988 0.906');
    t(
      54,
      y - 10,
      12.5,
      '${payState(b)} · ${b.pay == 'pix'
          ? 'Pix'
          : b.pay == 'cartao'
          ? 'Cartão'
          : 'Dinheiro/cartão no local'}',
      bold: true,
      col: '0.082 0.502 0.239',
    );
    t(54, y - 28, 10.5, 'Valor pago: ${money(b.price)}', col: '0.082 0.502 0.239');
  } else {
    r(40, y - 40, 515, 50, '0.996 0.953 0.780');
    t(
      54,
      y - 10,
      12.5,
      b.pay == 'pix' ? 'Pix informado — aguardando confirmação da equipe' : 'Pagamento no local (dinheiro ou cartão) — a pagar na unidade',
      bold: true,
      col: '0.706 0.325 0.035',
    );
    t(54, y - 28, 10.5, '${b.pay == 'pix' ? 'Valor a confirmar: ' : 'Valor a pagar: '}${money(b.price)}', col: '0.706 0.325 0.035');
  }
  y -= 74;
  t(40, y, 10, 'TOTAL DO SERVIÇO', bold: true, col: '0.39 0.45 0.55');
  t(40, y - 30, 26, money(b.price), bold: true, col: '0.114 0.306 0.847');
  r(40, 70, 515, 0.6, '0.89 0.91 0.94');
  t(40, 52, 9, 'Apresente o código da lavagem ${b.code} na unidade.', col: '0.39 0.45 0.55');
  t(40, 38, 9, 'Dúvidas? Fale com a Carwash: $supportEmail · Comprovante gerado em ${fmtDT(agora())}', col: '0.39 0.45 0.55');

  // monta o arquivo: cada objeto em bytes (Latin-1), com a tabela de posições (xref) no fim
  final content = latin1.encode(c.toString());
  final objs = <List<int>>[
    latin1.encode('<< /Type /Catalog /Pages 2 0 R >>'),
    latin1.encode('<< /Type /Pages /Kids [3 0 R] /Count 1 >>'),
    latin1.encode(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R /F2 6 0 R >> /XObject << /Im1 7 0 R >> >> /Contents 4 0 R >>',
    ),
    [...latin1.encode('<< /Length ${content.length} >>\nstream\n'), ...content, ...latin1.encode('endstream')],
    latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>'),
    latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>'),
    [
      ...latin1.encode(
        '<< /Type /XObject /Subtype /Image /Width $jpgW /Height $jpgH /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${jpg.length} >>\nstream\n',
      ),
      ...jpg,
      ...latin1.encode('\nendstream'),
    ],
  ];
  final out = BytesBuilder()..add(latin1.encode('%PDF-1.4\n'));
  final offs = <int>[];
  for (var k = 0; k < objs.length; k++) {
    offs.add(out.length);
    out
      ..add(latin1.encode('${k + 1} 0 obj\n'))
      ..add(objs[k])
      ..add(latin1.encode('\nendobj\n'));
  }
  final xref = out.length;
  out.add(
    latin1.encode(
      'xref\n0 ${objs.length + 1}\n0000000000 65535 f \n'
      '${offs.map((o) => '${o.toString().padLeft(10, '0')} 00000 n \n').join()}'
      'trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF',
    ),
  );
  return out.toBytes();
}

/// Gera e entrega o comprovante (download na web; compartilhar/salvar no celular).
Future<void> downloadReceipt(Agendamento? b) async {
  if (b == null) return;
  try {
    final jpg = (await rootBundle.load('assets/img/logo-comprovante.jpg')).buffer.asUint8List();
    final ok = await salvarArquivo(receiptPdf(b, jpg), 'comprovante-${b.code}.pdf', 'application/pdf');
    if (ok) toast('Comprovante em PDF gerado');
  } catch (_) {
    toast('Não foi possível gerar o comprovante. Tente de novo.');
  }
}
