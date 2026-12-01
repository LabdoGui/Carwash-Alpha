// Carwash — lib/validacoes.dart
// Regras dos formulários: e-mail @gmail/@outlook, senha forte, celular e placa Mercosul.
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'config.dart';
import 'utilidades.dart';

/// E-mail aceito no cadastro de clientes.
final emailRe = RegExp(r'^[^\s@]+@(gmail\.com|outlook\.com|outlook\.com\.br)$', caseSensitive: false);

/// E-mail aceito no login: o do cadastro e também o domínio da Carwash (conta de demonstração).
final emailLoginRe = RegExp(
  '^[^\\s@]+@(gmail\\.com|outlook\\.com|outlook\\.com\\.br|${RegExp.escape(staffDomain)})\$',
  caseSensitive: false,
);
final _special = RegExp(r'''[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>/?~`]''');

/// Requisitos da senha forte: [texto, teste].
final List<(String, bool Function(String))> passRules = [
  ('Mínimo 8 caracteres', (p) => p.length >= 8),
  ('1 letra maiúscula', (p) => RegExp(r'[A-Z]').hasMatch(p)),
  ('1 letra minúscula', (p) => RegExp(r'[a-z]').hasMatch(p)),
  ('1 número', (p) => RegExp(r'\d').hasMatch(p)),
  ('1 caractere especial (!@#\$%)', (p) => _special.hasMatch(p)),
];
bool strongPass(String p) => passRules.every((r) => r.$2(p));

final plateRe = RegExp(r'^[A-Z]{3}[0-9][A-Z][0-9]{2}$');

/// Máscara do celular: (11) 98765-4321
String maskPhone(String v) {
  final d = digits(v);
  final s = d.length > 11 ? d.substring(0, 11) : d;
  if (s.length <= 2) return s.isEmpty ? '' : '($s';
  if (s.length <= 7) return '(${s.substring(0, 2)}) ${s.substring(2)}';
  return '(${s.substring(0, 2)}) ${s.substring(2, 7)}-${s.substring(7)}';
}

bool validPhone(String v) => RegExp(r'^[1-9]{2}9\d{8}$').hasMatch(digits(v));

/// Placa: só letras maiúsculas e números, no máximo 7.
String maskPlate(String v) {
  final s = v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  return s.length > 7 ? s.substring(0, 7) : s;
}

/// Senha do cliente no modo local: SHA-256 de (e-mail + texto fixo + senha). Igual à versão web.
String hashPw(String email, String pw) => sha256.convert(utf8.encode('${email.toLowerCase()}|carwash|$pw')).toString();
