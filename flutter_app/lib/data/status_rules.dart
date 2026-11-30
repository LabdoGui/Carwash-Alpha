import '../core/config.dart';
import 'models.dart';

/// Regras de quando o status muda (iguais às do site, setStatus em regras-de-negocio.js).
/// Devolve só as colunas que precisam mudar em `bookings`.
Map<String, dynamic> statusChanges(Booking b, String status, {required String by, String note = '', DateTime? now}) {
  final t = (now ?? DateTime.now()).toUtc().toIso8601String();
  final isStaffName = AppConfig.staffNames.contains(by);
  final up = <String, dynamic>{'status': status};
  if (isStaffName && ((b.staff ?? '').isEmpty || status == Status.starting)) up['staff'] = by;
  if (status == Status.problem) up['problem'] = note.isNotEmpty ? note : (b.problem ?? '');
  if (status == Status.starting && b.arrivedAt == null) up['arrived_at'] = t;
  if (b.pay == Pay.local) {
    // pagamento no local: vira "pago" quando a lavagem é concluída
    if (status == Status.done && !b.paid) {
      up['paid'] = true;
      up['paid_at'] = t;
    } else if (status != Status.done && b.paid) {
      up['paid'] = false;
      up['paid_at'] = null;
    }
  }
  return up;
}
