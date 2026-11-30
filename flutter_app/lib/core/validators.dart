/// Regras dos formulários (as mesmas do site): e-mail @gmail/@outlook, senha forte, celular e placa Mercosul.
final _emailRe = RegExp(r'^[^\s@]+@(gmail\.com|outlook\.com|outlook\.com\.br)$', caseSensitive: false);
final _specialRe = RegExp(r'''[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>/?~`]''');
final _plateRe = RegExp(r'^[A-Z]{3}[0-9][A-Z][0-9]{2}$');

bool validEmail(String v) => _emailRe.hasMatch(v.trim());

/// Cada regra: texto e se a senha cumpre.
final passwordRules = <(String, bool Function(String))>[
  ('Mínimo 8 caracteres', (p) => p.length >= 8),
  ('1 letra maiúscula', (p) => RegExp('[A-Z]').hasMatch(p)),
  ('1 letra minúscula', (p) => RegExp('[a-z]').hasMatch(p)),
  ('1 número', (p) => RegExp(r'\d').hasMatch(p)),
  ('1 caractere especial (!@#\$%)', (p) => _specialRe.hasMatch(p)),
];

bool strongPassword(String p) => passwordRules.every((r) => r.$2(p));

String digitsOnly(String s) => s.replaceAll(RegExp(r'\D'), '');

String maskPhone(String v) {
  final d = digitsOnly(v);
  final x = d.length > 11 ? d.substring(0, 11) : d;
  if (x.isEmpty) return '';
  if (x.length <= 2) return '($x';
  if (x.length <= 7) return '(${x.substring(0, 2)}) ${x.substring(2)}';
  return '(${x.substring(0, 2)}) ${x.substring(2, 7)}-${x.substring(7)}';
}

bool validPhone(String v) => RegExp(r'^[1-9]{2}9\d{8}$').hasMatch(digitsOnly(v));

String maskPlate(String v) {
  final x = v.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  return x.length > 7 ? x.substring(0, 7) : x;
}

/// Placa Mercosul: 3 letras, 1 número, 1 letra e 2 números (ex.: ABC1D23).
bool validPlate(String v) => _plateRe.hasMatch(v);
