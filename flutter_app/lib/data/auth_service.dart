import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../core/terms.dart';
import 'models.dart';
import 'repository.dart';

/// Login e cadastro. A versão real usa o Supabase Auth; os testes usam uma em memória.
abstract class AuthService {
  /// Perfil de quem já estava logado ao abrir o app (ou null).
  Future<Profile?> restore();
  Future<Profile> signIn(String email, String password);
  Future<Profile> signUp({
    required String email,
    required String password,
    required String name,
    String socialName = '',
    bool useSocial = false,
    required String phone,
  });
  Future<void> signOut();
}

class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._db);
  final SupabaseClient _db;

  Future<Profile> _profile(String id) async {
    final row = await _db.from('profiles').select().eq('id', id).maybeSingle();
    if (row == null) throw AppFailure('Sua conta não tem perfil. Fale com o administrador.');
    return Profile.fromRow(row);
  }

  @override
  Future<Profile?> restore() async {
    final u = _db.auth.currentUser;
    if (u == null) return null;
    try {
      return await _profile(u.id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Profile> signIn(String email, String password) async {
    try {
      final r = await _db.auth.signInWithPassword(email: email.trim().toLowerCase(), password: password);
      return await _profile(r.user!.id);
    } on AuthException catch (e) {
      await _db.auth.signOut();
      throw AppFailure(authMessage(e.code, e.statusCode));
    } on PostgrestException catch (e) {
      await _db.auth.signOut();
      throw AppFailure(authMessage(e.code, '500'));
    }
  }

  @override
  Future<Profile> signUp({
    required String email,
    required String password,
    required String name,
    String socialName = '',
    bool useSocial = false,
    required String phone,
  }) async {
    try {
      final r = await _db.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {
          'name': name,
          'social_name': socialName,
          'use_social': useSocial,
          'phone': phone,
          'terms_at': DateTime.now().toUtc().toIso8601String(),
          'terms_v': termsVersion,
        },
      );
      if (r.session == null) {
        // "Confirm email" ligado no Supabase: o cadastro não devolve login na hora
        throw AppFailure('Enviamos um e-mail para confirmar o cadastro. Abra a mensagem, confirme e depois entre.');
      }
      return await _profile(r.user!.id);
    } on AuthException catch (e) {
      if (e.code == 'user_already_exists') throw AppFailure('Este e-mail já está cadastrado. Tente entrar.');
      throw AppFailure(authMessage(e.code, e.statusCode));
    }
  }

  @override
  Future<void> signOut() => _db.auth.signOut();
}

/// Texto para o usuário conforme o erro do servidor (não chama de "sem conexão" o que é outro problema).
String authMessage(String? code, String? status) {
  if (code == 'email_not_confirmed') {
    return 'Seu e-mail ainda não foi confirmado. Abra a mensagem de confirmação ou peça ao administrador para liberar a conta.';
  }
  if (code == 'invalid_credentials' || status == '400' || status == '401') return 'E-mail ou senha incorretos.';
  if (code == 'over_email_send_rate_limit') {
    return 'O limite de e-mails de cadastro foi atingido. Espere alguns minutos e tente de novo.';
  }
  if (status == '429') return 'Muitas tentativas seguidas. Espere alguns minutos e tente de novo.';
  if (status != null && status.isNotEmpty) {
    return 'O servidor respondeu com erro $status${code != null && code.isNotEmpty ? ' ($code)' : ''}. Tente de novo em instantes.';
  }
  return 'Sem conexão com o servidor. Tente de novo.';
}

/// Só para o app saber de qual lado (cliente ou equipe) a pessoa está entrando.
bool isStaffEmail(String email) => email.toLowerCase().endsWith('@${AppConfig.staffDomain}');
