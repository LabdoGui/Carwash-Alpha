// Carwash — lib/janelas.dart
// Janelas que abrem por cima da tela: senha do admin, acesso do colaborador, reclamação, Fale conosco,
// estorno e cancelamento. (A foto ampliada das unidades fica em telas/tela_unidades.dart.)
import 'package:material_ui/material_ui.dart';

import 'banco_local.dart';
import 'banco_supabase.dart';
import 'config.dart';
import 'interface.dart';
import 'navegacao.dart';
import 'regras_de_negocio.dart';
import 'tema.dart';
import 'utilidades.dart';

/// Abre uma janela no estilo do app (.overlay + .modal).
Future<T?> abrirJanela<T>(Widget Function(BuildContext) conteudo, {Color? fundo}) {
  final ctx = navigatorKey.currentContext;
  if (ctx == null) return Future.value();
  return showDialog<T>(context: ctx, barrierColor: fundo ?? const Color(0x8C020617), barrierDismissible: true, builder: conteudo);
}

/// Caixa branca da janela.
class Janela extends StatelessWidget {
  final List<Widget> children;
  final String titulo;
  const Janela({super.key, required this.titulo, required this.children});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(20),
            boxShadow: c.shadow,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              label: titulo,
              child: Pilha(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 0),
                    child: Text(
                      titulo,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.text),
                    ),
                  ),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ============ acesso do administrador ============ */
void abrirAcessoAdmin() => abrirJanela((_) => const _AcessoAdmin());

class _AcessoAdmin extends StatefulWidget {
  const _AcessoAdmin();
  @override
  State<_AcessoAdmin> createState() => _AcessoAdminState();
}

class _AcessoAdminState extends State<_AcessoAdmin> {
  final _pw = TextEditingController();
  String? _erro;
  bool _ocupado = false;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final v = _pw.text;
    setState(() => _erro = null);
    if (v.isEmpty) {
      setState(() => _erro = 'Informe a senha.');
      return;
    }
    if (SB.on) {
      setState(() => _ocupado = true);
      final r = await sbLogin(sbEmailStaff('admin'), v, false);
      if (r.ok && SB.ses?.role != 'admin') await sbEnd();
      if (!mounted) return;
      setState(() => _ocupado = false);
      if (!r.ok || SB.ses == null || SB.ses!.role != 'admin') {
        setState(
          () => _erro = r.ok
              ? 'Esta conta não é de administrador.'
              : r.msg == 'E-mail ou senha incorretos.'
              ? 'Senha incorreta.'
              : r.msg,
        );
        return;
      }
    } else if (v != adminPass) {
      setState(() => _erro = 'Senha incorreta.');
      return;
    }
    S.adminOk = true;
    go('admin');
  }

  @override
  Widget build(BuildContext context) => Janela(
    titulo: 'Acesso restrito',
    children: [
      Text('Área exclusiva da equipe Carwash.', style: muted(context)),
      Campo(
        label: 'Senha do administrador',
        controller: _pw,
        senha: true,
        autofocus: true,
        erro: _erro,
        onChanged: (_) => setState(() => _erro = null),
        onSubmitted: (_) => _entrar(),
      ),
      Linha2(
        Botao.ghost('Cancelar', onTap: () => Navigator.pop(context)),
        Botao(_ocupado ? 'Entrando…' : 'Entrar', onTap: _ocupado ? null : _entrar),
      ),
    ],
  );
}

/* ============ acesso do colaborador ============ */
void abrirAcessoColaborador() => abrirJanela((_) => const _AcessoColaborador());

class _AcessoColaborador extends StatefulWidget {
  const _AcessoColaborador();
  @override
  State<_AcessoColaborador> createState() => _AcessoColaboradorState();
}

class _AcessoColaboradorState extends State<_AcessoColaborador> {
  final _pw = TextEditingController();
  String? _nome, _erroNome, _erroPw;
  bool _ocupado = false;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final n = _nome, v = _pw.text;
    var ok = true;
    setState(() => _erroNome = _erroPw = null);
    if (n == null || !staff.contains(n)) {
      _erroNome = 'Selecione quem é você.';
      ok = false;
    }
    if (v.isEmpty) {
      _erroPw = 'Informe a senha.';
      ok = false;
    } else if (ok && !SB.on && v != staffPass(n!)) {
      _erroPw = 'Senha incorreta.';
      ok = false;
    }
    if (!ok) {
      setState(() {});
      return;
    }
    if (SB.on) {
      setState(() => _ocupado = true);
      final r = await sbLogin(sbEmailStaff(n!), v, false);
      if (r.ok && !sbIsStaff()) await sbEnd();
      if (!mounted) return;
      setState(() => _ocupado = false);
      if (!r.ok || !sbIsStaff()) {
        setState(
          () => _erroPw = r.ok
              ? 'Esta conta não é da equipe.'
              : r.msg == 'E-mail ou senha incorretos.'
              ? 'Senha incorreta.'
              : r.msg,
        );
        return;
      }
    }
    S.staffOk = true;
    S.staffName = n!;
    go('staff');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    OutlineInputBorder borda(Color cor) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: cor, width: 1.5),
    );
    final erroN = (_erroNome ?? '').isNotEmpty;
    return Janela(
      titulo: 'Acesso do colaborador',
      children: [
        Text('Escolha quem é você e digite a sua senha.', style: muted(context)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Quem é você?',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.text),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _nome,
              isExpanded: true,
              hint: Text('Selecione seu nome', style: TextStyle(color: c.muted)),
              dropdownColor: c.surface,
              borderRadius: BorderRadius.circular(12),
              style: TextStyle(color: c.text, fontSize: 16),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: c.inputBg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                border: borda(erroN ? c.bad : c.borderStrong),
                enabledBorder: borda(erroN ? c.bad : c.borderStrong),
                focusedBorder: borda(c.primary),
              ),
              items: [for (final n in staff) DropdownMenuItem(value: n, child: Text(n))],
              onChanged: (v) => setState(() {
                _nome = v;
                _erroNome = null;
              }),
            ),
            if (erroN) ErroCampo(_erroNome!),
          ],
        ),
        Campo(
          label: 'Senha do colaborador',
          controller: _pw,
          senha: true,
          erro: _erroPw,
          hint: SB.on ? 'A senha criada para você no sistema da Carwash.' : 'Seu nome seguido de @2026.',
          onChanged: (_) => setState(() => _erroPw = null),
          onSubmitted: (_) => _entrar(),
        ),
        Linha2(
          Botao.ghost('Cancelar', onTap: () => Navigator.pop(context)),
          Botao(_ocupado ? 'Entrando…' : 'Entrar', onTap: _ocupado ? null : _entrar),
        ),
      ],
    );
  }
}

/* ============ solicitações e cancelamento ============ */
/// type: 'Fale conosco', 'Reclamação', 'Estorno' ou 'Cancelamento'.
void abrirSolicitacao(String bookingId, String type) => abrirJanela((_) => _Solicitacao(bookingId, type));

class _Solicitacao extends StatefulWidget {
  final String bid, type;
  const _Solicitacao(this.bid, this.type);
  @override
  State<_Solicitacao> createState() => _SolicitacaoState();
}

class _SolicitacaoState extends State<_Solicitacao> {
  final _txt = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _txt.dispose();
    super.dispose();
  }

  void _enviar() {
    final txt = _txt.text.trim();
    final b = D.bookingById(widget.bid);
    if (widget.type == 'Cancelamento') {
      Navigator.pop(context);
      if (b == null || b.status != 'Aguardando') {
        render();
        toast('Só é possível cancelar antes de a lavagem começar.');
        return;
      }
      setStatus(b, 'Cancelado', txt.isNotEmpty ? txt : 'Cancelado pelo cliente', 'Cliente');
      final estorno = b.paid && b.pay == 'pix';
      if (estorno) {
        addReq(b, 'Estorno', 'Estorno solicitado automaticamente no cancelamento.${txt.isNotEmpty ? ' Motivo: $txt' : ''}');
      }
      save();
      render();
      toast(estorno ? 'Agendamento cancelado. Pedido de estorno aberto.' : 'Agendamento cancelado. O horário foi liberado.');
      return;
    }
    if (txt.length < 5) {
      setState(() => _erro = 'Escreva pelo menos 5 letras.');
      return;
    }
    if (b == null) return;
    addReq(b, widget.type, txt);
    save();
    Navigator.pop(context);
    render();
    toast('${widget.type} enviado(a). A equipe responde pelos contatos do seu cadastro.');
  }

  @override
  Widget build(BuildContext context) {
    final b = D.bookingById(widget.bid);
    if (b == null) return const SizedBox.shrink();
    final v = vehById(b.vehicleId), ty = widget.type, cancel = ty == 'Cancelamento';
    final t = switch (ty) {
      'Fale conosco' => (
        'Fale conosco',
        'Escreva sua mensagem. Ela fica registrada no seu agendamento e a equipe responde pelos contatos do seu cadastro.',
        'Sua mensagem',
      ),
      'Reclamação' => (
        'Registrar reclamação',
        'Conte o que aconteceu. A reclamação fica registrada e é analisada pela equipe.',
        'O que aconteceu?',
      ),
      'Estorno' => ('Solicitar estorno', 'Informe o motivo do pedido de estorno do Pix. A equipe analisa e retorna.', 'Motivo do estorno'),
      _ => (
        'Cancelar agendamento',
        'O horário será liberado. Só é possível cancelar antes de a lavagem começar.'
            '${b.paid && b.pay == 'pix' ? ' Como o Pix já foi pago, o pedido de estorno é aberto automaticamente.' : ''}',
        'Motivo (opcional)',
      ),
    };
    final c = context.c;
    return Janela(
      titulo: t.$1,
      children: [
        Text('${b.code} · ${v == null ? '' : '${v.model} · ${v.plate}'} · ${brDate(b.date)} às ${b.time}', style: muted(context)),
        Text(t.$2, style: TextStyle(fontSize: 13, color: c.text)),
        Campo(
          label: t.$3,
          controller: _txt,
          multilinha: true,
          linhas: 4,
          maxLength: 300,
          autofocus: true,
          erro: _erro,
          onChanged: (_) => setState(() => _erro = null),
          hintWidget: ty == 'Fale conosco'
              ? Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Prefere e-mail? '),
                    InkWell(
                      onTap: () => abrirLink('mailto:$supportEmail'),
                      child: Text(
                        supportEmail,
                        style: TextStyle(color: c.link, decoration: TextDecoration.underline, decorationColor: c.link),
                      ),
                    ),
                  ],
                )
              : null,
        ),
        Linha2(
          Botao.ghost('Voltar', onTap: () => Navigator.pop(context)),
          Botao(cancel ? 'Cancelar agendamento' : 'Enviar', onTap: _enviar, fontSize: cancel ? 14 : null),
        ),
      ],
    );
  }
}

/// Pergunta de sim/não (substitui o confirm() do navegador).
Future<bool> confirmar(String pergunta, {String sim = 'Remover', String nao = 'Cancelar'}) async {
  final r = await abrirJanela<bool>(
    (ctx) => Janela(
      titulo: pergunta,
      children: [Linha2(Botao.ghost(nao, onTap: () => Navigator.pop(ctx, false)), Botao(sim, onTap: () => Navigator.pop(ctx, true)))],
    ),
  );
  return r == true;
}
