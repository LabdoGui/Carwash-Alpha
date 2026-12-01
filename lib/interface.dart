// Carwash — lib/interface.dart
// Peças de interface reaproveitadas: cartão, botões, campos, avisos, cabeçalho, etapas, botão Voltar e rodapé.
// Cada uma reproduz uma classe do site (.card, .btn, .field, .opt, .chip, .seg, .stepper, .sum, .plate...).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'banco_local.dart';
import 'config.dart';
import 'icones.dart';
import 'navegacao.dart';
import 'tema.dart';

/* ============ textos ============ */
/// Título da tela (h1).
class H1 extends StatelessWidget {
  final String text;
  final double size;
  final double bottom;
  final TextAlign? align;
  const H1(this.text, {super.key, this.size = 24, this.bottom = 6, this.align});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Semantics(
      header: true,
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(fontSize: size, height: 1.2, letterSpacing: -.02 * size, fontWeight: FontWeight.w800, color: context.c.text),
      ),
    ),
  );
}

/// Subtítulo da seção (h2).
class H2 extends StatelessWidget {
  final String text;
  final EdgeInsets margin;
  final double size;
  const H2(this.text, {super.key, this.margin = const EdgeInsets.only(top: 20, bottom: 10), this.size = 16});
  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, height: 1.3, color: context.c.text),
      ),
    ),
  );
}

/// Texto de apoio abaixo do título (.sub).
class Sub extends StatelessWidget {
  final String? text;
  final Widget? child;
  final double bottom;
  final TextAlign? align;
  const Sub(this.text, {super.key, this.child, this.bottom = 18, this.align});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: context.c.muted, fontSize: 16, height: 1.45),
      textAlign: align,
      child: child ?? Text(text ?? ''),
    ),
  );
}

/// Etiqueta pequena em maiúsculas (.eyebrow).
class Eyebrow extends StatelessWidget {
  final String text;
  const Eyebrow(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .96, color: context.c.link),
    ),
  );
}

TextStyle muted(BuildContext context, [double size = 13]) => TextStyle(color: context.c.muted, fontSize: size);

/* ============ cartão ============ */
class Cartao extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? borda;
  final bool destaque;
  final EdgeInsets margin;
  const Cartao({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borda,
    this.destaque = false,
    this.margin = EdgeInsets.zero,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: destaque ? c.primary : (borda ?? c.border)),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          ...c.shadow,
          if (destaque) BoxShadow(color: c.ring, spreadRadius: 3),
        ],
      ),
      child: child,
    );
  }
}

/// Coluna com espaço de 14 entre os itens (.stack).
class Pilha extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  const Pilha({super.key, required this.children, this.gap = 14});
  @override
  Widget build(BuildContext context) {
    final l = children;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < l.length; i++) ...[if (i > 0) SizedBox(height: gap), l[i]],
      ],
    );
  }
}

/// Duas colunas iguais (.row2).
class Linha2 extends StatelessWidget {
  final Widget a, b;
  final double gap;
  const Linha2(this.a, this.b, {super.key, this.gap = 12});
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      SizedBox(width: gap),
      Expanded(child: b),
    ],
  );
}

/* ============ botões ============ */
enum TipoBotao { primary, outline, ghost }

class Botao extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final TipoBotao tipo;
  final String? icone;
  final bool sm;
  final bool full;
  final double? minHeight, fontSize;
  final EdgeInsets? padding;
  const Botao(
    this.label, {
    super.key,
    this.onTap,
    this.tipo = TipoBotao.primary,
    this.icone,
    this.sm = false,
    this.full = true,
    this.minHeight,
    this.fontSize,
    this.padding,
  });
  const Botao.outline(
    this.label, {
    super.key,
    this.onTap,
    this.icone,
    this.sm = false,
    this.full = true,
    this.minHeight,
    this.fontSize,
    this.padding,
  }) : tipo = TipoBotao.outline;
  const Botao.ghost(
    this.label, {
    super.key,
    this.onTap,
    this.icone,
    this.sm = false,
    this.full = true,
    this.minHeight,
    this.fontSize,
    this.padding,
  }) : tipo = TipoBotao.ghost;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg, bd) = switch (tipo) {
      TipoBotao.primary => (c.primary, c.primaryInk, Colors.transparent),
      TipoBotao.outline => (Colors.transparent, c.link, c.primary),
      TipoBotao.ghost => (c.surface2, c.text, c.border),
    };
    final r = BorderRadius.circular(sm ? 10 : 14);
    final fs = fontSize ?? (sm ? 14 : 16);
    final conteudo = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icone != null) ...[Ic(icone!, size: sm ? 16 : (fs < 16 ? 18 : 20), color: fg), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: fs, color: fg, height: 1.2),
          ),
        ),
      ],
    );
    final b = Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: bd, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          mouseCursor: onTap == null ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
          hoverColor: tipo == TipoBotao.primary ? c.primaryHover.withValues(alpha: .55) : c.primary.withValues(alpha: .06),
          focusColor: c.ring,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight ?? (sm ? 38 : 50)),
            child: Padding(
              padding: padding ?? EdgeInsets.symmetric(horizontal: sm ? 14 : 20, vertical: 6),
              child: Center(widthFactor: 1, child: conteudo),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: full ? SizedBox(width: double.infinity, child: b) : b,
    );
  }
}

/// Botão com cara de link (.linkbtn).
class LinkBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final String? icone;
  final double fontSize;
  final bool sublinhado;
  final Color? color;
  const LinkBtn(this.label, {super.key, this.onTap, this.icone, this.fontSize = 16, this.sublinhado = true, this.color});
  @override
  Widget build(BuildContext context) {
    final cor = color ?? context.c.link;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[Ic(icone!, size: fontSize + 2, color: cor), const SizedBox(width: 5)],
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: cor,
                    fontWeight: FontWeight.w600,
                    fontSize: fontSize,
                    decoration: sublinhado ? TextDecoration.underline : null,
                    decorationColor: cor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão "Voltar" do topo da tela.
class Voltar extends StatelessWidget {
  final String? to;
  final VoidCallback? onTap;
  final String label;
  const Voltar({super.key, this.to, this.onTap, this.label = 'Voltar'});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Transform.translate(
      offset: const Offset(-6, -4),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: LinkBtn(label, icone: 'back', sublinhado: false, onTap: onTap ?? () => go(to!)),
      ),
    ),
  );
}

/// Abre um endereço (site, mapa, telefone, WhatsApp ou e-mail).
Future<void> abrirLink(String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok) toast('Não foi possível abrir o link.');
}

/* ============ campos de formulário ============ */
class Campo extends StatefulWidget {
  final String label;
  final Widget? labelExtra;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String placeholder, hint;
  final Widget? hintWidget;
  final String? erro;
  final bool senha;
  final bool multilinha;
  final int linhas;
  final int? maxLength;
  final TextInputType? teclado;
  final List<TextInputFormatter>? formatos;
  final Iterable<String>? autofill;
  final TextCapitalization capitalizacao;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? acao;
  final bool autofocus;
  const Campo({
    super.key,
    required this.label,
    required this.controller,
    this.labelExtra,
    this.focusNode,
    this.placeholder = '',
    this.hint = '',
    this.hintWidget,
    this.erro,
    this.senha = false,
    this.multilinha = false,
    this.linhas = 3,
    this.maxLength,
    this.teclado,
    this.formatos,
    this.autofill,
    this.capitalizacao = TextCapitalization.none,
    this.onChanged,
    this.onSubmitted,
    this.acao,
    this.autofocus = false,
  });
  @override
  State<Campo> createState() => _CampoState();
}

class _CampoState extends State<Campo> {
  late FocusNode _fn = widget.focusNode ?? FocusNode();
  bool _ver = false;

  @override
  void initState() {
    super.initState();
    _fn.addListener(_foco);
  }

  void _foco() => setState(() {});

  @override
  void didUpdateWidget(Campo old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      _fn.removeListener(_foco);
      if (old.focusNode == null) _fn.dispose();
      _fn = widget.focusNode ?? FocusNode();
      _fn.addListener(_foco);
    }
  }

  @override
  void dispose() {
    _fn.removeListener(_foco);
    if (widget.focusNode == null) _fn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, w = widget, invalido = (w.erro ?? '').isNotEmpty;
    OutlineInputBorder borda(Color cor) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: cor, width: 1.5),
    );
    final campo = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: _fn.hasFocus ? [BoxShadow(color: c.ring, spreadRadius: 4)] : const [],
      ),
      child: TextField(
        controller: w.controller,
        focusNode: _fn,
        obscureText: w.senha && !_ver,
        enableSuggestions: !w.senha,
        autocorrect: !w.senha && w.multilinha,
        keyboardType: w.multilinha ? TextInputType.multiline : w.teclado,
        textInputAction: w.acao ?? (w.multilinha ? TextInputAction.newline : null),
        inputFormatters: [if (w.maxLength != null) LengthLimitingTextInputFormatter(w.maxLength), ...?w.formatos],
        autofillHints: w.autofill,
        textCapitalization: w.capitalizacao,
        minLines: w.multilinha ? w.linhas : 1,
        maxLines: w.multilinha ? w.linhas + 4 : 1,
        autofocus: w.autofocus,
        onChanged: w.onChanged,
        onSubmitted: w.onSubmitted,
        style: TextStyle(color: c.text, fontSize: 16, height: w.multilinha ? 1.4 : 1.2),
        cursorColor: c.primary,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: c.inputBg,
          hintText: w.placeholder,
          hintStyle: TextStyle(color: c.muted.withValues(alpha: .8)),
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: w.multilinha ? 12 : 14),
          border: borda(invalido ? c.bad : c.borderStrong),
          enabledBorder: borda(invalido ? c.bad : c.borderStrong),
          focusedBorder: borda(invalido ? c.bad : c.primary),
          constraints: w.multilinha ? const BoxConstraints(minHeight: 84) : const BoxConstraints(minHeight: 48),
          suffixIcon: w.senha
              ? Padding(
                  padding: const EdgeInsets.all(4),
                  child: Tooltip(
                    message: _ver ? 'Ocultar senha' : 'Mostrar senha',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _ver = !_ver),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(child: Ic(_ver ? 'eyeoff' : 'eye', size: 24, color: c.muted)),
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
    // o rótulo e o campo viram um item só para o leitor de tela (como <label for> no site)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: w.label),
                      if (w.labelExtra != null)
                        WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: w.labelExtra!),
                    ],
                  ),
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: c.text),
                ),
              ),
              campo,
            ],
          ),
        ),
        if (w.hintWidget != null || w.hint.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: DefaultTextStyle.merge(
              style: TextStyle(fontSize: 12.5, color: c.muted),
              child: w.hintWidget ?? Text(w.hint),
            ),
          ),
        if (invalido) ErroCampo(w.erro!),
      ],
    );
  }
}

/// Mensagem de erro de um campo (.err).
class ErroCampo extends StatelessWidget {
  final String msg;
  const ErroCampo(this.msg, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Semantics(
      liveRegion: true,
      child: Text(
        msg,
        style: TextStyle(fontSize: 13, color: context.c.bad, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Caixa "Não foi possível continuar. Corrija: ..." (.formerr).
class ErroForm extends StatelessWidget {
  final String msg;
  const ErroForm(this.msg, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.badSoft,
          border: Border.all(color: c.bad),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          msg,
          style: TextStyle(color: c.bad, fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
    );
  }
}

/// Monta a mensagem do .formerr a partir dos campos com erro.
String msgErroForm(Map<String, String?> erros, Map<String, String> rotulos) {
  final ruins = rotulos.keys.where((k) => (erros[k] ?? '').isNotEmpty).map((k) => rotulos[k]!).toList();
  return ruins.isEmpty ? '' : 'Não foi possível continuar. Corrija: ${ruins.join(', ')}.';
}

/* ============ escolhas ============ */
/// Duas opções grandes com ícone (.seg).
class Seg extends StatelessWidget {
  final List<(String valor, String icone, String label)> opcoes;
  final String? valor;
  final ValueChanged<String> onTap;
  const Seg({super.key, required this.opcoes, required this.valor, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      children: [
        for (var i = 0; i < opcoes.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              checked: valor == opcoes[i].$1,
              button: true,
              child: Material(
                color: valor == opcoes[i].$1 ? c.primarySoft : c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: valor == opcoes[i].$1 ? c.primary : c.borderStrong, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onTap(opcoes[i].$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    child: Column(
                      children: [
                        Ic(opcoes[i].$2, size: 30, color: valor == opcoes[i].$1 ? c.link : c.muted),
                        const SizedBox(height: 6),
                        Text(
                          opcoes[i].$3,
                          style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Uma "pílula" de escolha (.chip).
class Pilula extends StatelessWidget {
  final String label;
  final bool sel;
  final VoidCallback onTap;
  final double fontSize, minHeight;
  final EdgeInsets padding;
  const Pilula(
    this.label, {
    super.key,
    required this.sel,
    required this.onTap,
    this.fontSize = 14,
    this.minHeight = 40,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: sel,
      button: true,
      child: Material(
        color: sel ? c.primary : c.surface,
        shape: StadiumBorder(side: BorderSide(color: sel ? c.primary : c.borderStrong, width: 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: padding,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: fontSize, color: sel ? c.primaryInk : c.text, height: 1.3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Várias pílulas que quebram linha (.chips).
class Pilulas extends StatelessWidget {
  final List<Widget> children;
  const Pilulas({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: children);
}

/// Cartão de opção com ícone, título e descrição (.opt).
class Opcao extends StatelessWidget {
  final String? icone;
  final Widget? iconeWidget;
  final String titulo;
  final String? descricao;
  final Widget? descricaoWidget;
  final List<Widget> fim;
  final bool sel, hub, tick, chev;
  final VoidCallback? onTap;
  final EdgeInsets margin;
  const Opcao({
    super.key,
    this.icone,
    this.iconeWidget,
    required this.titulo,
    this.descricao,
    this.descricaoWidget,
    this.fim = const [],
    this.sel = false,
    this.hub = false,
    this.tick = false,
    this.chev = false,
    this.onTap,
    this.margin = EdgeInsets.zero,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final icoSize = hub ? 54.0 : 40.0;
    return Padding(
      padding: margin,
      child: Semantics(
        button: onTap != null,
        selected: tick ? sel : null,
        child: Material(
          color: sel ? c.primarySoft : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: sel ? c.primary : c.borderStrong, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            mouseCursor: onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
            child: Padding(
              padding: hub ? const EdgeInsets.symmetric(horizontal: 16, vertical: 18) : const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: icoSize,
                    height: icoSize,
                    decoration: BoxDecoration(
                      color: hub ? c.primarySoft : (sel ? c.surface : c.surface2),
                      borderRadius: BorderRadius.circular(hub ? 16 : 12),
                    ),
                    child: Center(
                      child: iconeWidget ?? Ic(icone ?? 'car', size: hub ? 28 : 22, color: c.link),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          titulo,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: hub ? 17 : 16, color: c.text, height: 1.3),
                        ),
                        if (descricao != null)
                          Padding(
                            padding: EdgeInsets.only(top: hub ? 2 : 0),
                            child: Text(descricao!, style: TextStyle(color: c.muted, fontSize: 13, height: 1.35)),
                          ),
                        ?descricaoWidget,
                      ],
                    ),
                  ),
                  for (final f in fim) ...[const SizedBox(width: 12), f],
                  if (tick) ...[const SizedBox(width: 12), Marca(sel: sel)],
                  if (chev) ...[const SizedBox(width: 12), Ic('chev', size: 20, color: c.muted)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bolinha de selecionado (.tick).
class Marca extends StatelessWidget {
  final bool sel;
  const Marca({super.key, required this.sel});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: sel ? c.primary : null,
        border: Border.all(color: sel ? c.primary : c.borderStrong, width: 2),
      ),
      child: sel ? Center(child: Ic('check', size: 12, color: c.primaryInk, stroke: 2.6)) : null,
    );
  }
}

/// Etapas do agendamento (.stepper).
class Etapas extends StatelessWidget {
  final int n;
  const Etapas(this.n, {super.key});
  static const _l = ['Veículo', 'Serviço', 'Local', 'Horário', 'Pagar'];
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final estreito = MediaQuery.sizeOf(context).width <= 380;
    return Semantics(
      label: 'Etapas do agendamento: ${_l[n]}, etapa ${n + 1} de 5',
      child: Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 18),
        child: Row(
          children: [
            for (var i = 0; i < _l.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 5,
                      decoration: BoxDecoration(color: i <= n ? c.primary : c.border, borderRadius: BorderRadius.circular(5)),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _l[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: estreito ? 10 : 11, fontWeight: FontWeight.w600, color: i == n ? c.link : c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/* ============ resumo, placa, código, etiquetas ============ */
/// Uma linha do resumo: rótulo à esquerda e valor à direita (.sum div).
class ItemResumo {
  final String rotulo;
  final String? valor;
  final Widget? valorWidget;
  final bool total;
  const ItemResumo(this.rotulo, this.valor, {this.valorWidget, this.total = false});
}

class Resumo extends StatelessWidget {
  final List<ItemResumo> itens;
  const Resumo(this.itens, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = <Widget>[];
    for (final it in itens) {
      final linha = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            it.rotulo,
            style: TextStyle(color: c.muted, fontSize: it.total ? 18 : 15),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  it.valorWidget ??
                  Text(
                    it.valor ?? '',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: it.total ? FontWeight.w800 : FontWeight.w600,
                      fontSize: it.total ? 18 : 15,
                      color: it.total ? c.link : c.text,
                    ),
                  ),
            ),
          ),
        ],
      );
      if (l.isNotEmpty) l.add(SizedBox(height: it.total ? 0 : 10));
      l.add(
        it.total
            ? Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.borderStrong)),
                ),
                child: linha,
              )
            : linha,
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: l);
  }
}

/// Placa Mercosul (.plate): faixa azul em cima, fundo branco.
class Placa extends StatelessWidget {
  final String plate;
  final double fontSize;
  const Placa(this.plate, {super.key, this.fontSize = 14});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 1, 8, 1),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      border: Border(
        top: const BorderSide(color: Color(0xFF1D4ED8), width: 6),
        left: BorderSide(color: context.c.text, width: 1.5),
        right: BorderSide(color: context.c.text, width: 1.5),
        bottom: BorderSide(color: context.c.text, width: 1.5),
      ),
    ),
    child: Text(
      plate,
      softWrap: false,
      style: TextStyle(
        fontFamily: 'JetBrainsMono',
        fontFamilyFallback: fonteMono,
        fontWeight: FontWeight.w700,
        letterSpacing: fontSize * .08,
        fontSize: fontSize,
        color: const Color(0xFF0F172A),
        height: 1.3,
      ),
    ),
  );
}

/// Código da lavagem em destaque (.code) ou pequeno (.cw).
class Codigo extends StatelessWidget {
  final String code;
  final bool pequeno;
  const Codigo(this.code, {super.key, this.pequeno = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final estilo = TextStyle(
      fontFamily: 'JetBrainsMono',
      fontFamilyFallback: fonteMono,
      fontWeight: pequeno ? FontWeight.w700 : FontWeight.w800,
      letterSpacing: pequeno ? .5 : 1.9,
      fontSize: pequeno ? 12.5 : 16,
      color: c.text,
    );
    return Container(
      padding: pequeno ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2) : const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(pequeno ? 7 : 10)),
      // o código grande pode ser selecionado e copiado
      child: pequeno ? Text(code, style: estilo, softWrap: false) : SelectableText(code, style: estilo),
    );
  }
}

/// Etiqueta cinza (.tag).
class Etiqueta extends StatelessWidget {
  final String text;
  final Color? cor, fundo;
  const Etiqueta(this.text, {super.key, this.cor, this.fundo});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    decoration: BoxDecoration(color: fundo ?? context.c.surface2, borderRadius: BorderRadius.circular(8)),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cor ?? context.c.muted),
    ),
  );
}

/// Selo colorido do status, com bolinha (.badge).
class Selo extends StatelessWidget {
  final String status;
  final String cls;
  const Selo(this.status, this.cls, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, cor = c.st(cls);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c.stSoft(cls), borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cor),
          ),
        ],
      ),
    );
  }
}

/// Observação em caixa tracejada (.notice).
class Aviso extends StatelessWidget {
  final String? text;
  final Widget? child;
  final EdgeInsets margin;
  const Aviso(this.text, {super.key, this.child, this.margin = const EdgeInsets.only(top: 10)});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: margin,
      child: CustomPaint(
        painter: _BordaTracejada(c.borderStrong, 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(12)),
          child: DefaultTextStyle.merge(
            style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.45),
            child: child ?? Text(text ?? ''),
          ),
        ),
      ),
    );
  }
}

class _BordaTracejada extends CustomPainter {
  final Color cor;
  final double raio;
  _BordaTracejada(this.cor, this.raio);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(raio)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_BordaTracejada old) => old.cor != cor;
}

/// Linha tracejada horizontal.
class LinhaTracejada extends StatelessWidget {
  const LinhaTracejada({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(double.infinity, 1), painter: _Tracos(context.c.borderStrong));
}

class _Tracos extends CustomPainter {
  final Color cor;
  _Tracos(this.cor);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = cor
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), p);
    }
  }

  @override
  bool shouldRepaint(_Tracos old) => old.cor != cor;
}

/// Faixa de alerta (.banner warn/bad).
class Faixa extends StatelessWidget {
  final String text;
  final bool ruim;
  final EdgeInsets margin;
  const Faixa(this.text, {super.key, this.ruim = false, this.margin = const EdgeInsets.only(top: 12)});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: margin,
      child: Semantics(
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: ruim ? c.badSoft : c.warnSoft, borderRadius: BorderRadius.circular(12)),
          child: Text(
            text,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ruim ? c.bad : c.warn),
          ),
        ),
      ),
    );
  }
}

/// Barra de progresso (.bar).
class Barra extends StatelessWidget {
  final double fracao;
  const Barra(this.fracao, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 6,
      decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(6)),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fracao.clamp(0, 1).toDouble(),
        child: Container(
          decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}

/// "Status ao vivo" com bolinha verde pulsando (.live).
class AoVivo extends StatefulWidget {
  final Widget texto;
  const AoVivo(this.texto, {super.key});
  @override
  State<AoVivo> createState() => _AoVivoState();
}

class _AoVivoState extends State<AoVivo> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _a.stop();
    } else if (!_a.isAnimating) {
      _a.repeat();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _a,
          builder: (_, _) {
            final t = (_a.value / .7).clamp(0.0, 1.0);
            return Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: c.ok,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF22C55E).withValues(alpha: .6 * (1 - t)),
                    spreadRadius: 8 * t,
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 7),
        DefaultTextStyle.merge(
          style: TextStyle(fontSize: 12.5, color: c.muted, fontWeight: FontWeight.w600),
          child: widget.texto,
        ),
      ],
    );
  }
}

/* ============ cabeçalho e rodapé ============ */
class Cabecalho extends StatelessWidget {
  const Cabecalho({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, t = curTheme(), estreito = MediaQuery.sizeOf(context).width <= 380;
    Widget botao(String valor, String icone, String label) {
      final on = t == valor;
      return Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? c.primary : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setTheme(valor),
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: EdgeInsets.symmetric(horizontal: estreito ? 9 : 11, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Ic(icone, size: 16, color: on ? c.primaryInk : c.muted),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? c.primaryInk : c.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 14),
      child: Row(
        children: [
          Visibility(
            visible: S.screen != 'login',
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Semantics(label: 'Carwash', image: true, child: const Logo(height: 36)),
          ),
          const Spacer(),
          Semantics(
            label: 'Tema do aplicativo',
            container: true,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(999),
                boxShadow: c.shadow,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [botao('light', 'sun', 'Claro'), botao('dark', 'moon', 'Escuro')]),
            ),
          ),
        ],
      ),
    );
  }
}

class Rodape extends StatelessWidget {
  final VoidCallback? sair;
  const Rodape({super.key, this.sair});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final logado = S.user != null && S.screen != 'admin' && S.screen != 'staff' && !['login', 'register'].contains(S.screen);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: DefaultTextStyle.merge(
        textAlign: TextAlign.center,
        style: TextStyle(color: c.muted, fontSize: 12.5),
        child: Column(
          children: [
            if (logado && sair != null) LinkBtn('Sair da conta', fontSize: 13, onTap: sair),
            const Text('Carwash · Qualidade e Brilho Impecável para o seu Veículo'),
            if (S.screen == 'login')
              LinkBtn('Ver o código-fonte do projeto', fontSize: 12.5, color: c.muted, onTap: () => abrirLink(sourceUrl)),
          ],
        ),
      ),
    );
  }
}
