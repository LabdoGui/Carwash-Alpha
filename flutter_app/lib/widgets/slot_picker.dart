import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../data/models.dart';

/// Escolha de dia (próximos 7) e horário livre de uma unidade.
/// Horário livre = não ocupado por ninguém (taken) e que ainda não passou hoje.
class SlotPicker extends StatelessWidget {
  const SlotPicker({
    super.key,
    required this.unitId,
    required this.taken,
    required this.date,
    required this.time,
    required this.onDate,
    required this.onTime,
    this.now,
  });
  final String unitId;
  final List<TakenSlot> taken;
  final String? date;
  final String? time;
  final ValueChanged<String> onDate;
  final ValueChanged<String> onTime;
  final DateTime? now;

  bool _free(String d, String t) =>
      !taken.any((x) => x.unitId == unitId && x.date == d && x.time == t) && !slotPast(d, t, now);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final days = nextDays(now);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Dia', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      SizedBox(
        // a altura acompanha o tamanho de letra do aparelho, para o texto nunca cortar
        height: MediaQuery.textScalerOf(context).scale(100),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: days.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final d = days[i];
            final k = dayKey(d);
            final free = AppConfig.slots.where((s) => _free(k, s)).length;
            final sel = k == date;
            return Semantics(
              button: true,
              selected: sel,
              label: '${weekdayShort(d)} ${d.day}, $free horários livres',
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: free == 0 ? null : () => onDate(k),
                child: Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? t.colorScheme.primary : t.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: sel ? t.colorScheme.primary : t.colorScheme.outlineVariant),
                  ),
                  child: Opacity(
                    opacity: free == 0 ? 0.45 : 1,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                      Text(weekdayShort(d), style: TextStyle(fontSize: 12, color: sel ? Colors.white : t.colorScheme.onSurfaceVariant)),
                      Text('${d.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: sel ? Colors.white : null)),
                      // numa linha só: encolhe em vez de quebrar quando a letra do aparelho é grande
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(free == 0 ? 'lotado' : '$free livres', maxLines: 1, style: TextStyle(fontSize: 11, color: sel ? Colors.white : t.colorScheme.onSurfaceVariant)),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 18),
      Text('Horário', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      if (date == null)
        Text('Escolha um dia para ver os horários.', style: TextStyle(color: t.colorScheme.onSurfaceVariant))
      else
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in AppConfig.slots)
            ChoiceChip(
              label: Text(s),
              selected: s == time,
              onSelected: _free(date!, s) ? (_) => onTime(s) : null,
              tooltip: _free(date!, s) ? null : 'Horário indisponível',
            ),
        ]),
    ]);
  }
}
