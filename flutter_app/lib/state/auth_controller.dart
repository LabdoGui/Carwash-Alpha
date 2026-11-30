import 'package:flutter/foundation.dart';

import '../data/auth_service.dart';
import '../data/models.dart';
import '../data/repository.dart';

/// Quem está logado. O roteador observa este objeto e troca de tela quando o perfil muda.
class AuthController extends ChangeNotifier {
  AuthController(this._service);
  final AuthService _service;

  Profile? profile;

  /// false enquanto o app confere se já havia login ao abrir.
  bool ready = false;
  bool busy = false;

  /// Chamados depois de entrar e ao sair (para carregar e limpar os dados).
  Future<void> Function(Profile)? onSignedIn;
  VoidCallback? onSignedOut;

  Future<void> init() async {
    profile = await _service.restore();
    if (profile != null) await onSignedIn?.call(profile!);
    ready = true;
    notifyListeners();
  }

  Future<void> _run(Future<Profile> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      profile = await action();
      await onSignedIn?.call(profile!);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Lança [AppFailure] com texto pronto para mostrar.
  Future<void> signIn(String email, String password) => _run(() => _service.signIn(email, password));

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    String socialName = '',
    bool useSocial = false,
    required String phone,
  }) =>
      _run(() => _service.signUp(
            email: email,
            password: password,
            name: name,
            socialName: socialName,
            useSocial: useSocial,
            phone: phone,
          ));

  Future<void> signOut() async {
    try {
      await _service.signOut();
    } catch (_) {}
    profile = null;
    onSignedOut?.call();
    notifyListeners();
  }
}

/// Texto de um erro qualquer para mostrar ao usuário.
String failureText(Object e) => e is AppFailure ? e.message : 'Algo deu errado. Tente de novo.';
