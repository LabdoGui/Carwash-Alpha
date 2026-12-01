// Carwash — lib/exportar_excel.dart
// Gera planilhas Excel (.xlsx) dos painéis do admin, sem bibliotecas: XML do Office dentro de um ZIP.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Número formatado na planilha: dinheiro (R$) ou porcentagem.
class XlsNum {
  final double v;
  final String f; // 'money' ou 'pct'
  XlsNum.money(num v) : v = v.toDouble(), f = 'money';
  XlsNum.pct(num v) : v = v.toDouble(), f = 'pct';
}

class Planilha {
  final String name;
  final List<List<Object?>> rows;
  const Planilha(this.name, this.rows);
}

final List<int> _crcT = List.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int crc32(List<int> u) {
  var c = 0xffffffff;
  for (final b in u) {
    c = _crcT[(c ^ b) & 255] ^ (c >> 8);
  }
  return (c ^ 0xffffffff) & 0xffffffff;
}

/// ZIP sem compressão (método "store"), suficiente para o .xlsx.
Uint8List zipStore(List<(String, String)> files) {
  final out = BytesBuilder(), cen = BytesBuilder();
  final now = DateTime.now();
  final dt = (now.hour << 11) | (now.minute << 5) | (now.second >> 1);
  final dd = ((now.year - 1980) << 9) | (now.month << 5) | now.day;
  var off = 0;
  for (final (name, text) in files) {
    final nm = utf8.encode(name), data = utf8.encode(text), crc = crc32(data);
    final lh = ByteData(30)
      ..setUint32(0, 0x04034b50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, 0x0800, Endian.little)
      ..setUint16(8, 0, Endian.little)
      ..setUint16(10, dt, Endian.little)
      ..setUint16(12, dd, Endian.little)
      ..setUint32(14, crc, Endian.little)
      ..setUint32(18, data.length, Endian.little)
      ..setUint32(22, data.length, Endian.little)
      ..setUint16(26, nm.length, Endian.little)
      ..setUint16(28, 0, Endian.little);
    out
      ..add(lh.buffer.asUint8List())
      ..add(nm)
      ..add(data);
    final ch = ByteData(46)
      ..setUint32(0, 0x02014b50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, 20, Endian.little)
      ..setUint16(8, 0x0800, Endian.little)
      ..setUint16(10, 0, Endian.little)
      ..setUint16(12, dt, Endian.little)
      ..setUint16(14, dd, Endian.little)
      ..setUint32(16, crc, Endian.little)
      ..setUint32(20, data.length, Endian.little)
      ..setUint32(24, data.length, Endian.little)
      ..setUint16(28, nm.length, Endian.little)
      ..setUint32(42, off, Endian.little);
    cen
      ..add(ch.buffer.asUint8List())
      ..add(nm);
    off += 30 + nm.length + data.length;
  }
  final cl = cen.length;
  final end = ByteData(22)
    ..setUint32(0, 0x06054b50, Endian.little)
    ..setUint16(8, files.length, Endian.little)
    ..setUint16(10, files.length, Endian.little)
    ..setUint32(12, cl, Endian.little)
    ..setUint32(16, off, Endian.little);
  out
    ..add(cen.toBytes())
    ..add(end.buffer.asUint8List());
  return out.toBytes();
}

String xe(Object? s) => (s ?? '')
    .toString()
    .replaceAll(RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Letra da coluna: 0 → A, 26 → AA.
String colL(int i) {
  var s = '';
  i++;
  while (i > 0) {
    final m = (i - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    i = (i - 1) ~/ 26;
  }
  return s;
}

/// Célula: texto → string; XlsNum → número formatado; num → número.
String xlsCell(Object? v, int r, int c) {
  final ref = '${colL(c)}${r + 1}';
  if (r == 0) return '<c r="$ref" s="1" t="inlineStr"><is><t>${xe(v)}</t></is></c>';
  if (v is XlsNum) return '<c r="$ref" s="${v.f == 'money' ? 2 : 3}"><v>${v.v}</v></c>';
  if (v is num) return '<c r="$ref"><v>$v</v></c>';
  if (v == null || v == '') return '';
  return '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${xe(v)}</t></is></c>';
}

String sheetXml(List<List<Object?>> rows) {
  final nc = max(1, rows.fold<int>(0, (a, r) => max(a, r.length)));
  final w = <int>[];
  for (var c = 0; c < nc; c++) {
    var m = 8;
    for (final r in rows) {
      final v = c < r.length ? r[c] : null;
      final s = v is XlsNum ? (v.f == 'money' ? 'R\$ ${v.v.toStringAsFixed(2)}' : '00,0%') : (v ?? '').toString();
      m = max(m, min(60, s.length + 2));
    }
    w.add(m);
  }
  final b = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><sheetFormatPr defaultRowHeight="15"/><cols>',
  );
  for (var i = 0; i < w.length; i++) {
    b.write('<col min="${i + 1}" max="${i + 1}" width="${w[i]}" customWidth="1"/>');
  }
  b.write('</cols><sheetData>');
  for (var i = 0; i < rows.length; i++) {
    b.write('<row r="${i + 1}">');
    for (var c = 0; c < rows[i].length; c++) {
      b.write(xlsCell(rows[i][c], i, c));
    }
    b.write('</row>');
  }
  b.write('</sheetData>');
  if (rows.length > 1) b.write('<autoFilter ref="A1:${colL(nc - 1)}${rows.length}"/>');
  b.write('</worksheet>');
  return b.toString();
}

Uint8List xlsxBytes(List<Planilha> sheets) {
  final used = <String>{};
  final names = sheets.map((s) {
    var n = s.name.replaceAll(RegExp(r'[\[\]\*\?/\\:]'), ' ').trim();
    if (n.length > 31) n = n.substring(0, 31);
    if (n.isEmpty) n = 'Planilha';
    var k = n, i = 2;
    while (used.contains(k.toLowerCase())) {
      k = '${n.length > 28 ? n.substring(0, 28) : n} ${i++}';
    }
    used.add(k.toLowerCase());
    return k;
  }).toList();
  const h = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  final dn = StringBuffer('<definedNames>');
  for (var i = 0; i < sheets.length; i++) {
    final rows = sheets[i].rows;
    final nc = max(1, rows.fold<int>(0, (a, r) => max(a, r.length)));
    if (rows.length > 1) {
      dn.write(
        '<definedName name="_xlnm._FilterDatabase" localSheetId="$i" hidden="1">\''
        '${xe(names[i]).replaceAll("'", "''")}\'!\$A\$1:\$${colL(nc - 1)}\$${rows.length}</definedName>',
      );
    }
  }
  dn.write('</definedNames>');
  final files = <(String, String)>[
    (
      '[Content_Types].xml',
      '$h<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
          '${List.generate(sheets.length, (i) => '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>').join()}</Types>',
    ),
    (
      '_rels/.rels',
      '$h<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    ),
    (
      'xl/workbook.xml',
      '$h<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
          '${List.generate(names.length, (i) => '<sheet name="${xe(names[i])}" sheetId="${i + 1}" r:id="rId${i + 1}"/>').join()}</sheets>$dn</workbook>',
    ),
    (
      'xl/_rels/workbook.xml.rels',
      '$h<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '${List.generate(sheets.length, (i) => '<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>').join()}'
          '<Relationship Id="rId${sheets.length + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>',
    ),
    (
      'xl/styles.xml',
      '$h<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="2"><numFmt numFmtId="164" formatCode="&quot;R\$&quot;\\ #,##0.00"/><numFmt numFmtId="165" formatCode="0.0%"/></numFmts><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font></fonts><fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FF1D4ED8"/><bgColor indexed="64"/></patternFill></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="4"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>',
    ),
    for (var i = 0; i < sheets.length; i++) ('xl/worksheets/sheet${i + 1}.xml', sheetXml(sheets[i].rows)),
  ];
  return zipStore(files);
}
