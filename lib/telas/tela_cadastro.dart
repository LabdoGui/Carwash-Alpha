// Carwash — lib/telas/tela_cadastro.dart
// TELA 01B — Cadastro do cliente, com nome social e aceite das regras e da política de uso.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../banco_supabase.dart';
import '../config.dart';
import '../eventos.dart';
import '../icones.dart';
import '../interface.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utilidades.dart';
import '../validacoes.dart';

/// Versão das regras de uso aceita no cadastro.
const termsV = '1.0';

/// Regras e política de uso (texto-modelo — revise com o responsável pelo projeto).
const termos = [
  (
    '1. Cadastro e dados pessoais',
    'Informe dados verdadeiros. Seu nome, e-mail e celular ficam guardados no cadastro e são usados somente para o atendimento da Carwash (confirmar, avisar ou resolver algo sobre a sua lavagem), conforme a LGPD. Você pode cadastrar um nome social e escolher ser chamado(a) por ele no aplicativo; o nome civil continua no cadastro para a equipe.',
  ),
  (
    '2. Veículos e placa Mercosul',
    'Só aceitamos placas no padrão Mercosul: 3 letras, 1 número, 1 letra e 2 números (exemplo: ABC1D23). Cada placa pode ser cadastrada uma única vez. Um veículo com agendamentos não pode ser removido.',
  ),
  (
    '3. Agendamentos',
    'Atendemos nas unidades FMU da cidade de São Paulo, das 08:00 às 17:00, em horários de 1 em 1 hora. Ao escolher um horário ele fica reservado para você por 15 minutos, enquanto você finaliza o pedido. Cada horário comporta um único agendamento por unidade.',
  ),
  (
    '4. Serviços e observações',
    'Os valores são os exibidos na tabela de serviços. O campo “Algo a dizer?” é lido pelo colaborador, mas não altera o serviço contratado nem o preço.',
  ),
  (
    '5. Preferência de colaborador',
    'Você pode indicar um colaborador de preferência. É apenas um pedido: não garantimos que você será atendido(a) por ele, pois isso depende de quem estiver disponível no horário.',
  ),
  (
    '6. Pagamento',
    'Você pode pagar por Pix (QR Code ou Copia e Cola; a equipe confirma o recebimento) ou escolher “Pagar no local”, em dinheiro ou cartão, na unidade. O pagamento no local é registrado como recebido quando a lavagem é concluída.',
  ),
  (
    '7. Chegada e tolerância',
    'Chegue no horário e apresente o código da lavagem ao colaborador. Há tolerância de 15 minutos; depois disso o horário pode ser remanejado.',
  ),
  (
    '8. Cancelamento, reagendamento e estorno',
    'Você pode cancelar ou reagendar enquanto a lavagem estiver como “Aguardando”. Depois que ela começar, não é mais possível. Em caso de Pix já pago, o pedido de estorno é registrado e analisado pela equipe.',
  ),
  (
    '9. Reclamações e Fale conosco',
    'Em “Meus agendamentos” você pode registrar reclamações e falar com a equipe. Tudo fica registrado no seu cadastro e é respondido pelos contatos informados ou pelo e-mail $supportEmail.',
  ),
  (
    '10. Problemas durante a lavagem',
    'Se algo acontecer, o colaborador registra o problema e o status passa a “Com Problema”. A equipe entra em contato com você pelos dados do cadastro.',
  ),
  (
    '11. Uso adequado',
    'Não é permitido usar dados falsos, fazer agendamentos sem intenção de comparecer ou tentar acessar áreas restritas da equipe. Contas com uso indevido podem ser suspensas.',
  ),
];

/// Aplica a máscara do celular enquanto a pessoa digita.
class MascaraCelular extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final t = maskPhone(newValue.text);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class TelaCadastro extends StatefulWidget {
  const TelaCadastro({super.key});
  @override
  State<TelaCadastro> createState() => _TelaCadastroState();
}

class _TelaCadastroState extends State<TelaCadastro> {
  final _name = TextEditingController(),
      _social = TextEditingController(),
      _email = TextEditingController(),
      _phone = TextEditingController(),
      _pw = TextEditingController();
  bool _useSocial = false, _ocupado = false;
  final Map<String, String?> _erros = {};
  String _formErr = '';
  final _termosScroll = ScrollController();

  @override
  void dispose() {
    for (final c in [_name, _social, _email, _phone, _pw]) {
      c.dispose();
    }
    _termosScroll.dispose();
    super.dispose();
  }

  void _limpa(String k) => setState(() {
    _erros[k] = null;
    _formErr = '';
  });

  void _falha() => setState(
    () => _formErr = msgErroForm(_erros, {
      'name': 'Nome completo',
      'social': 'Nome social (opcional)',
      'email': 'E-mail',
      'phone': 'Celular (WhatsApp)',
      'password': 'Senha',
      'terms': 'Regras e política de uso do app',
    }),
  );

  Future<void> _criar() async {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        social = _social.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        email = _email.text.trim().toLowerCase(),
        phone = _phone.text,
        pw = _pw.text;
    _erros.clear();
    if (name.split(' ').where((x) => x.length > 1).length < 2) _erros['name'] = 'Informe nome e sobrenome.';
    if (social.isNotEmpty && social.length < 2) _erros['social'] = 'Nome social muito curto.';
    if (_useSocial && social.isEmpty) _erros['social'] = 'Informe o nome social ou desmarque a opção abaixo.';
    if (!emailRe.hasMatch(email)) {
      _erros['email'] = 'Use um e-mail @gmail ou @outlook válido.';
    } else if (!SB.on && D.users.any((u) => u.email == email)) {
      _erros['email'] = 'Este e-mail já está cadastrado. Tente entrar.';
    }
    if (!validPhone(phone)) _erros['phone'] = 'Informe um celular válido, com DDD.';
    if (!strongPass(pw)) _erros['password'] = 'A senha ainda não atende a todos os requisitos.';
    if (S.terms != 'yes') {
      _erros['terms'] = S.terms == 'no'
          ? 'Sem concordar com as regras e a política de uso não é possível criar a conta.'
          : 'Leia as regras e escolha “Concordo” para continuar.';
    }
    if (_erros.values.any((e) => e != null)) return _falha();
    if (SB.on) {
      setState(() => _ocupado = true);
      final r = await sbRegister(email, pw, {
        'name': name,
        'social_name': social,
        'use_social': social.isNotEmpty && _useSocial,
        'phone': maskPhone(phone),
        'terms_at': DateTime.now().toUtc().toIso8601String(),
        'terms_v': termsV,
      });
      final me = r.ok ? D.userById(r.ses!.uid) : null;
      if (!mounted) return;
      setState(() => _ocupado = false);
      if (me == null) {
        final msg = r.ok ? 'Não foi possível criar o perfil. Tente de novo.' : r.msg;
        if (r.code == 'exists') {
          _erros['email'] = msg;
          return _falha();
        }
        // erro do servidor: a mensagem vai no aviso do formulário, sem culpar nenhum campo (nem as regras de uso)
        setState(() => _formErr = msg);
        return;
      }
      S.terms = null;
      startSession(me);
      return;
    }
    final u = Usuario(
      id: uid(),
      name: name,
      socialName: social,
      useSocial: social.isNotEmpty && _useSocial,
      email: email,
      phone: maskPhone(phone),
      hash: hashPw(email, pw),
      termsAt: agora(),
      termsV: termsV,
      createdAt: agora(),
    );
    D.users.add(u);
    save();
    S.terms = null;
    startSession(u);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pw = _pw.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Voltar(to: 'login', label: 'Voltar ao login'),
        const H1('Criar conta'),
        const Sub('Leva menos de um minuto.'),
        AutofillGroup(
          child: Cartao(
            child: Pilha(
              children: [
                Campo(
                  label: 'Nome completo',
                  controller: _name,
                  placeholder: 'Maria da Silva',
                  hint: 'Nome e sobrenome, como está no documento.',
                  autofill: const [AutofillHints.name],
                  capitalizacao: TextCapitalization.words,
                  erro: _erros['name'],
                  onChanged: (_) => _limpa('name'),
                ),
                Campo(
                  label: 'Nome social ',
                  labelExtra: Text(
                    '(opcional)',
                    style: TextStyle(color: c.muted, fontWeight: FontWeight.w500, fontSize: 14),
                  ),
                  controller: _social,
                  placeholder: 'Como você prefere ser chamado(a)',
                  capitalizacao: TextCapitalization.words,
                  erro: _erros['social'],
                  onChanged: (_) => _limpa('social'),
                ),
                InkWell(
                  onTap: () => setState(() {
                    _useSocial = !_useSocial;
                    _erros['social'] = null;
                  }),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _useSocial,
                          activeColor: c.primary,
                          side: BorderSide(color: c.borderStrong, width: 1.5),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: (v) => setState(() {
                            _useSocial = v ?? false;
                            _erros['social'] = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Quero ser chamado(a) pelo nome social no aplicativo', style: TextStyle(fontSize: 14, color: c.text)),
                      ),
                    ],
                  ),
                ),
                Campo(
                  label: 'E-mail',
                  controller: _email,
                  placeholder: 'seunome@gmail.com',
                  hint: 'Use um e-mail @gmail ou @outlook.',
                  teclado: TextInputType.emailAddress,
                  autofill: const [AutofillHints.email],
                  erro: _erros['email'],
                  onChanged: (_) => _limpa('email'),
                ),
                Campo(
                  label: 'Celular (WhatsApp)',
                  controller: _phone,
                  placeholder: '(11) 98765-4321',
                  hint: 'Com DDD. Fica salvo no cadastro para a equipe falar com você quando precisar.',
                  teclado: TextInputType.phone,
                  autofill: const [AutofillHints.telephoneNumber],
                  formatos: [MascaraCelular()],
                  erro: _erros['phone'],
                  onChanged: (_) => _limpa('phone'),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Campo(
                      label: 'Senha',
                      controller: _pw,
                      placeholder: 'Crie uma senha forte',
                      senha: true,
                      autofill: const [AutofillHints.newPassword],
                      erro: _erros['password'],
                      onChanged: (_) => _limpa('password'),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      label: 'Requisitos da senha',
                      child: LayoutBuilder(
                        builder: (context, k) {
                          final w = (k.maxWidth - 10) / 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            children: [for (final r in passRules) SizedBox(width: w, child: _Regra(r.$1, r.$2(pw)))],
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Regras e política de uso do app',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.text),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 230),
                      decoration: BoxDecoration(
                        color: c.surface2,
                        border: Border.all(color: c.borderStrong, width: 1.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Scrollbar(
                        controller: _termosScroll,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: _termosScroll,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < termos.length; i++) ...[
                                Padding(
                                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12, bottom: 2),
                                  child: Text(
                                    termos[i].$1,
                                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.text),
                                  ),
                                ),
                                Text(termos[i].$2, style: TextStyle(fontSize: 13, height: 1.5, color: c.text)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Seg(
                      opcoes: const [('yes', 'check', 'Concordo'), ('no', 'trash', 'Discordo')],
                      valor: S.terms,
                      onTap: (v) => setState(() {
                        S.terms = v;
                        _erros['terms'] = null;
                        _formErr = '';
                      }),
                    ),
                    if ((_erros['terms'] ?? '').isNotEmpty) ErroCampo(_erros['terms']!),
                    if (S.terms == 'no')
                      const Faixa('Sem concordar com as regras e a política de uso não é possível criar a conta.', ruim: true),
                  ],
                ),
                if (_formErr.isNotEmpty) ErroForm(_formErr),
                Botao(_ocupado ? 'Criando conta…' : 'Criar conta', onTap: _ocupado ? null : _criar),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Regra extends StatelessWidget {
  final String texto;
  final bool ok;
  const _Regra(this.texto, this.ok);
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ok ? c.ok : null,
            border: Border.all(color: ok ? c.ok : c.borderStrong, width: 1.5),
          ),
          child: ok ? Center(child: Ic('check', size: 10, color: c.bg, stroke: 2.6)) : null,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(fontSize: 12.5, color: ok ? c.ok : c.muted, fontWeight: ok ? FontWeight.w600 : FontWeight.w400),
          ),
        ),
      ],
    );
  }
}
