import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../data/repository.dart';
import '../../state/auth_controller.dart';
import 'auth_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _error = null);
    try {
      await context.read<AuthController>().signIn(_email.text, _pass.text);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthController>().busy;
    return AuthFrame(
      title: 'Entrar',
      subtitle: 'Agende a lavagem do seu carro ou moto em poucos toques.',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Informe seu e-mail.' : null,
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _pass,
                validator: (v) => (v ?? '').isEmpty ? 'Informe sua senha.' : null,
              ),
              if (_error != null) ...[const SizedBox(height: 14), formError(_error)!],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy ? null : _submit,
                child: busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Text('Entrar'),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => context.go('/register'), child: const Text('Criar conta')),
        const SizedBox(height: 4),
        TextButton(onPressed: () => context.go('/staff-login'), child: const Text('Sou da equipe')),
      ],
    );
  }
}

/// Entrada de colaboradores e do administrador.
class StaffLoginPage extends StatefulWidget {
  const StaffLoginPage({super.key});

  @override
  State<StaffLoginPage> createState() => _StaffLoginPageState();
}

class _StaffLoginPageState extends State<StaffLoginPage> {
  static const _admin = 'Administrador';
  final _form = GlobalKey<FormState>();
  final _pass = TextEditingController();
  String? _who;
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _error = null);
    final auth = context.read<AuthController>();
    try {
      await auth.signIn(_who == _admin ? AppConfig.adminEmail : AppConfig.staffEmail(_who!), _pass.text);
      if (auth.profile?.isStaff != true) {
        await auth.signOut();
        if (mounted) setState(() => _error = 'Esta conta não é da equipe.');
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message == 'E-mail ou senha incorretos.' ? 'Senha incorreta.' : e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthController>().busy;
    return AuthFrame(
      title: 'Acesso da equipe',
      subtitle: 'Escolha quem você é e digite a sua senha.',
      showBack: true,
      children: [
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(
              initialValue: _who,
              decoration: const InputDecoration(labelText: 'Quem é você?'),
              items: [for (final n in [...AppConfig.staffNames, _admin]) DropdownMenuItem(value: n, child: Text(n))],
              onChanged: (v) => setState(() => _who = v),
              validator: (v) => v == null ? 'Selecione quem é você.' : null,
            ),
            const SizedBox(height: 14),
            PasswordField(controller: _pass, validator: (v) => (v ?? '').isEmpty ? 'Informe a senha.' : null),
            if (_error != null) ...[const SizedBox(height: 14), formError(_error)!],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: busy ? null : _submit,
              child: busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Text('Entrar'),
            ),
          ]),
        ),
      ],
    );
  }
}
