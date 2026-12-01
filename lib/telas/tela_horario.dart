// Carwash — lib/telas/tela_horario.dart
// TELA 05 — Dia e horário (também usada para reagendar).
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../config.dart';
import '../eventos.dart';
import '../interface.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

class TelaHorario extends StatelessWidget {
  const TelaHorario({super.key});
  @override
  Widget build(BuildContext context) {
    final d = S.draft, rs = S.resched != null, unit = d.unit!;
    final opts = dateOptions(unit);
    if (d.date == null || !opts.any((o) => o.k == d.date && o.free > 0)) {
      final f = opts.where((o) => o.free > 0);
      d.date = f.isNotEmpty ? f.first.k : opts.first.k;
      if (d.time != null && !slotFree(unit, d.date!, d.time!)) d.time = null;
    }
    final date = d.date!;
    final datas = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
      child: Row(
        children: [
          for (var i = 0; i < opts.length; i++) ...[if (i > 0) const SizedBox(width: 8), _Data(opts[i], sel: d.date == opts[i].k)],
        ],
      ),
    );
    final horarios = LayoutBuilder(
      builder: (context, k) {
        final w = (k.maxWidth - 20) / 3;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final t in slots)
              SizedBox(
                width: w,
                child: _Horario(unit, date, t, sel: d.time == t),
              ),
          ],
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!rs) const Etapas(3),
        Voltar(to: rs ? 'mybookings' : 'unit'),
        H1(rs ? 'Reagendar: escolha o novo dia e horário' : 'Escolha o dia e o horário'),
        Sub('$unit · horários de 1 em 1 hora, das 08:00 às 17:00.'),
        Semantics(label: 'Datas', container: true, child: datas),
        const SizedBox(height: 6),
        Semantics(label: 'Horários disponíveis em ${brDate(date)}', container: true, child: horarios),
        const SizedBox(height: 18),
        Botao(
          d.time != null
              ? '${rs ? 'Confirmar novo horário · ' : 'Continuar · '}${brDate(date)} às ${d.time}'
              : (rs ? 'Confirmar novo horário' : 'Continuar'),
          onTap: d.time == null ? null : (rs ? doResched : () => go('checkout')),
        ),
      ],
    );
  }
}

class _Data extends StatelessWidget {
  final OpcaoData o;
  final bool sel;
  const _Data(this.o, {required this.sel});
  @override
  Widget build(BuildContext context) {
    final c = context.c, livre = o.free > 0;
    return Semantics(
      button: true,
      selected: sel,
      enabled: livre,
      label: '${wkShort(o.k)}, ${brDate(o.k)}${livre ? '' : ' (sem horários)'}',
      child: Opacity(
        opacity: livre ? 1 : .45,
        child: Material(
          color: sel ? c.primary : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: sel ? c.primary : c.borderStrong, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: livre
                ? () {
                    releaseHold();
                    S.draft.date = o.k;
                    S.draft.time = null;
                    render();
                  }
                : null,
            child: SizedBox(
              width: 62,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Column(
                  children: [
                    Text(
                      o.wd.toUpperCase(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: sel ? c.primaryInk : c.muted),
                    ),
                    Text(
                      '${o.day}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: sel ? c.primaryInk : c.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Horario extends StatelessWidget {
  final String unit, date, t;
  final bool sel;
  const _Horario(this.unit, this.date, this.t, {required this.sel});
  @override
  Widget build(BuildContext context) {
    final c = context.c, livre = slotFree(unit, date, t);
    final motivo = livre
        ? ''
        : (bookedAt(unit, date, t)
              ? 'Ocupado'
              : heldAt(unit, date, t)
              ? 'Reservado'
              : 'Encerrado');
    final borda = BorderSide(color: sel ? c.primary : c.borderStrong, width: 1.5);
    return Semantics(
      button: true,
      selected: sel,
      enabled: livre,
      label: livre ? t : '$t, $motivo',
      child: Material(
        color: sel ? c.primary : (livre ? c.surface : c.surface2),
        shape: livre ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: borda) : null,
        borderRadius: livre ? null : BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: livre ? null : _Tracejado(c.borderStrong),
          child: InkWell(
            onTap: livre
                ? () {
                    S.draft.time = t;
                    holdSlot();
                    render();
                  }
                : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        color: sel ? c.primaryInk : (livre ? c.text : c.muted),
                        decoration: livre ? null : TextDecoration.lineThrough,
                        decorationColor: c.muted,
                      ),
                    ),
                    if (!livre)
                      Text(
                        motivo,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: c.muted, height: 1.1),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Borda tracejada dos horários indisponíveis.
class _Tracejado extends CustomPainter {
  final Color cor;
  _Tracejado(this.cor);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(.75), const Radius.circular(12)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Tracejado old) => old.cor != cor;
}
