// Carwash — lib/telas/tela_login.dart
// TELA 01A — Login (com os acessos da equipe: Admin e Colaborador).
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../banco_supabase.dart';
import '../config.dart';
import '../eventos.dart';
import '../icones.dart';
import '../instalar.dart';
import '../interface.dart';
import '../modelos.dart';
import '../navegacao.dart';
import '../tema.dart';
import '../validacoes.dart';

class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});
  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _email = TextEditingController(), _pw = TextEditingController();
  final Map<String, String?> _erros = {};
  String _formErr = '';
  bool _ocupado = false;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  void _limpa(String k) => setState(() {
    _erros[k] = null;
    _formErr = '';
  });

  void _falha() => setState(() => _formErr = msgErroForm(_erros, {'email': 'E-mail', 'password': 'Senha'}));

  /// Preenche o e-mail e a senha da conta de demonstração e entra.
  Future<void> _entrarDemo() {
    _email.text = demoEmail;
    _pw.text = demoSenha;
    _erros.clear();
    _formErr = '';
    return _entrar();
  }

  Future<void> _entrar() async {
    final email = _email.text.trim().toLowerCase(), pw = _pw.text;
    _erros.clear();
    if (email.isEmpty) {
      _erros['email'] = 'Informe seu e-mail.';
    } else if (!emailLoginRe.hasMatch(email)) {
      _erros['email'] = 'Use um e-mail @gmail ou @outlook.';
    }
    if (pw.isEmpty) _erros['password'] = 'Informe sua senha.';
    if (_erros.values.any((e) => e != null)) return _falha();
    if (SB.on) {
      setState(() => _ocupado = true);
      final r = await sbLogin(email, pw, true);
      final me = r.ok ? D.userById(r.ses!.uid) : null;
      if (r.ok && me == null) await sbEnd();
      if (!mounted) return;
      setState(() => _ocupado = false);
      if (me == null) {
        _erros['password'] = r.ok ? 'Esta conta não é de cliente. Use o acesso da equipe.' : r.msg;
        return _falha();
      }
      startSession(me);
      return;
    }
    final u = achar(D.users, (x) => x.email == email && x.hash != null);
    if (u == null || u.hash != hashPw(email, pw)) {
      _erros['password'] = 'E-mail ou senha incorretos.';
      return _falha();
    }
    startSession(u);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final largo = MediaQuery.sizeOf(context).width >= 900;
    final hero = Column(
      crossAxisAlignment: largo ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Semantics(
          header: true,
          label: 'Carwash',
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: largo ? 500 : 360),
            child: Transform.translate(offset: Offset(largo ? -6 : 0, 0), child: const Logo(completo: true)),
          ),
        ),
        SizedBox(height: largo ? 10 : 12),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: largo ? 460 : double.infinity),
          child: Text(
            'Qualidade e Brilho Impecável para o seu Veículo',
            textAlign: largo ? TextAlign.left : TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: largo ? 20 : 15),
          ),
        ),
        if (largo) ...[
          const SizedBox(height: 26),
          for (final (n, t) in [
            ('1', 'Escolha o veículo e o serviço'),
            ('2', 'Selecione a unidade FMU e o horário'),
            ('3', 'Pague como preferir e receba o código da lavagem'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(10)),
                    child: Center(
                      child: Text(
                        n,
                        style: TextStyle(color: c.link, fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t, style: TextStyle(fontSize: 16, color: c.text)),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
    final lado = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AutofillGroup(
          child: Cartao(
            child: Pilha(
              children: [
                const H1('Entrar', size: 20, bottom: 0),
                Campo(
                  label: 'E-mail',
                  controller: _email,
                  placeholder: 'seunome@gmail.com',
                  hint: 'Use um e-mail @gmail ou @outlook.',
                  teclado: TextInputType.emailAddress,
                  autofill: const [AutofillHints.email],
                  acao: TextInputAction.next,
                  erro: _erros['email'],
                  onChanged: (_) => _limpa('email'),
                ),
                Campo(
                  label: 'Senha',
                  controller: _pw,
                  placeholder: 'Sua senha',
                  senha: true,
                  autofill: const [AutofillHints.password],
                  erro: _erros['password'],
                  onChanged: (_) => _limpa('password'),
                  onSubmitted: (_) => _entrar(),
                ),
                if (_formErr.isNotEmpty) ErroForm(_formErr),
                Botao(_ocupado ? 'Entrando…' : 'Entrar', onTap: _ocupado ? null : _entrar),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              Expanded(child: Divider(color: c.border, height: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('ainda não tem conta?', style: muted(context)),
              ),
              Expanded(child: Divider(color: c.border, height: 1)),
            ],
          ),
        ),
        Botao.outline('Criar Conta', onTap: () => go('register')),
        // atalho para apresentar o app: entra com a conta de cliente de demonstração
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Center(child: LinkBtn('Usar a conta de demonstração', fontSize: 14, onTap: _ocupado ? null : _entrarDemo)),
        ),
        if (podeInstalar())
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Botao.outline(
              'Instalar aplicativo no celular',
              onTap: () async {
                await instalar();
                render();
              },
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [_linkEquipe(context, 'Admin', openAdmin), const SizedBox(width: 10), _linkEquipe(context, 'Colaborador', openStaff)],
          ),
        ),
      ],
    );
    if (!largo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.only(top: 10, bottom: 22), child: hero),
          lado,
        ],
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * .68),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(flex: 115, child: hero),
          const SizedBox(width: 64),
          Expanded(
            flex: 100,
            child: Center(
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: lado),
            ),
          ),
        ],
      ),
    );
  }

  Widget _linkEquipe(BuildContext context, String label, VoidCallback onTap) {
    final c = context.c;
    return Opacity(
      opacity: .85,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Ic('lock', size: 13, color: c.muted),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: c.muted, fontSize: 12.5)),
            ],
          ),
        ),
      ),
    );
  }
}
