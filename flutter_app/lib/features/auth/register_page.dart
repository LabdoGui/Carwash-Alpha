import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/terms.dart';
import '../../core/validators.dart';
import '../../data/repository.dart';
import '../../state/auth_controller.dart';
import 'auth_widgets.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _social = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  bool _useSocial = false;
  bool _agree = false;
  bool _agreeError = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _social, _email, _phone, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = _form.currentState!.validate();
    setState(() => _agreeError = !_agree);
    if (!ok || !_agree) return;
    setState(() => _error = null);
    try {
      await context.read<AuthController>().signUp(
            email: _email.text,
            password: _pass.text,
            name: _name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
            socialName: _social.text.trim(),
            useSocial: _useSocial && _social.text.trim().isNotEmpty,
            phone: _phone.text,
          );
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthController>().busy;
    final t = Theme.of(context);
    return AuthFrame(
      title: 'Criar conta',
      subtitle: 'Leva menos de um minuto.',
      showBack: true,
      children: [
        Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Nome completo'),
              validator: (v) =>
                  (v ?? '').trim().split(RegExp(r'\s+')).where((x) => x.length > 1).length < 2 ? 'Informe nome e sobrenome.' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _social,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome social (opcional)'),
              validator: (v) {
                final s = (v ?? '').trim();
                if (s.isNotEmpty && s.length < 2) return 'Nome social muito curto.';
                if (_useSocial && s.isEmpty) return 'Informe o nome social ou desmarque a opção abaixo.';
                return null;
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _useSocial,
              onChanged: (v) => setState(() => _useSocial = v ?? false),
              title: const Text('Usar o nome social no app'),
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-mail'),
              validator: (v) => validEmail(v ?? '') ? null : 'Use um e-mail @gmail ou @outlook válido.',
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [MaskFormatter(maskPhone)],
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: const InputDecoration(labelText: 'Celular com DDD', hintText: '(11) 91234-5678'),
              validator: (v) => validPhone(v ?? '') ? null : 'Informe um celular válido, com DDD.',
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _pass,
              label: 'Crie uma senha',
              onChanged: (_) => setState(() {}),
              validator: (v) => strongPassword(v ?? '') ? null : 'A senha precisa cumprir todas as regras abaixo.',
            ),
            const SizedBox(height: 6),
            PasswordRules(_pass.text),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _agree,
              onChanged: (v) => setState(() {
                _agree = v ?? false;
                _agreeError = false;
              }),
              title: Text.rich(TextSpan(children: [
                const TextSpan(text: 'Li e concordo com as '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: GestureDetector(
                    onTap: () => showTerms(context, termsSections),
                    child: Text('Regras e política de uso', style: TextStyle(color: t.colorScheme.primary, decoration: TextDecoration.underline)),
                  ),
                ),
              ])),
            ),
            if (_agreeError)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 6),
                child: Text('Para criar a conta, é preciso concordar com as regras de uso.', style: TextStyle(color: t.colorScheme.error, fontSize: 12)),
              ),
            if (_error != null) ...[const SizedBox(height: 8), formError(_error)!],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: busy ? null : _submit,
              child: busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Text('Criar conta'),
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: () => context.go('/login'), child: const Text('Já tenho conta')),
          ]),
        ),
      ],
    );
  }
}
