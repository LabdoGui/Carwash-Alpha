// Carwash — lib/utilidades.dart
// Funções pequenas usadas em todo o app: datas, dinheiro em R$, ids e nomes.
import 'dart:math';

String pad(int n) => n.toString().padLeft(2, '0');

/// Data → 'AAAA-MM-DD'
String dkey(DateTime d) => '${d.year}-${pad(d.month)}-${pad(d.day)}';

/// 'AAAA-MM-DD' → data local
DateTime parseKey(String k) {
  final p = k.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// 'AAAA-MM-DD' → 'DD/MM/AAAA'
String brDate(String k) {
  final p = k.split('-');
  return '${p[2]}/${p[1]}/${p[0]}';
}

const _diasCurtos = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
const _diasLongos = ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'];
const _meses = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

/// Dia da semana curto: 'seg', 'ter'...
String wkShort(String k) => _diasCurtos[parseKey(k).weekday - 1];

/// Dia da semana por extenso: 'segunda-feira'...
String wkLong(String k) => _diasLongos[parseKey(k).weekday - 1];

/// Mês por extenso com ano: 'dezembro de 2026'
String mesAno(DateTime d) => '${_meses[d.month - 1]} de ${d.year}';

String todayKey() => dkey(DateTime.now());

int agora() => DateTime.now().millisecondsSinceEpoch;

/// Dinheiro no formato brasileiro: R$ 1.234,56 (com espaço não separável, como o Intl do navegador).
String money(num n) {
  final neg = n < 0;
  final cents = (n.abs() * 100).round();
  final inteiro = (cents ~/ 100).toString();
  final buf = StringBuffer();
  for (var i = 0; i < inteiro.length; i++) {
    if (i > 0 && (inteiro.length - i) % 3 == 0) buf.write('.');
    buf.write(inteiro[i]);
  }
  return '${neg ? '-' : ''}R\$ $buf,${pad(cents % 100)}';
}

final _rnd = Random.secure();

/// Texto aleatório em base 36 (0-9 e a-z) com [len] caracteres.
String randomBase36(int len) {
  final s = StringBuffer();
  for (var i = 0; i < len; i++) {
    s.write('0123456789abcdefghijklmnopqrstuvwxyz'[_rnd.nextInt(36)]);
  }
  return s.toString();
}

/// Identificador curto e aleatório (8 letras/números + 4 do relógio).
String uid() {
  final t = agora().toRadixString(36);
  return randomBase36(8) + t.substring(max(0, t.length - 4));
}

String firstName(String? n) {
  final p = (n ?? '').trim().split(RegExp(r'\s+'));
  return p.isEmpty ? '' : p.first;
}

String digits(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');

/// Horário (HH:MM) de um instante em milissegundos.
String hhmm(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch(ts);
  return '${pad(d.hour)}:${pad(d.minute)}';
}

/// 'DD/MM/AAAA às HH:MM'
String fmtDT(int ts) {
  final d = DateTime.fromMillisecondsSinceEpoch(ts);
  return '${pad(d.day)}/${pad(d.month)}/${d.year} às ${pad(d.hour)}:${pad(d.minute)}';
}

/// Porcentagem com uma casa decimal e vírgula: 12,5%
String pctS(num n, num t) {
  if (t == 0) return '0%';
  final v = (n / t * 1000).round() / 10;
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return '${s.replaceAll('.', ',')}%';
}
