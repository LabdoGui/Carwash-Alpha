import '../core/config.dart';

/// Unidade FMU.
class UnitInfo {
  const UnitInfo({required this.id, this.address = '', this.lat, this.lng, this.approx = false});
  final String id;
  final String address;
  final double? lat;
  final double? lng;
  final bool approx;

  String get city => '${id.replaceFirst('FMU ', '')} · São Paulo/SP';

  factory UnitInfo.fromRow(Map<String, dynamic> r) => UnitInfo(
        id: r['id'] as String,
        address: (r['address'] as String?) ?? '',
        lat: (r['lat'] as num?)?.toDouble(),
        lng: (r['lng'] as num?)?.toDouble(),
        approx: (r['approx'] as bool?) ?? false,
      );
}

class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.group,
    required this.name,
    required this.price,
    this.description = '',
    this.onlyCategory,
  });
  final String id;
  final String group;
  final String name;
  final double price;
  final String description;

  /// Se preenchido, só vale para esse tipo de veículo (ex.: couro só para carro).
  final String? onlyCategory;

  bool fits(String category) => onlyCategory == null || onlyCategory == category;

  factory ServiceItem.fromRow(Map<String, dynamic> r) => ServiceItem(
        id: r['id'] as String,
        group: r['grp'] as String,
        name: r['name'] as String,
        price: (r['price'] as num).toDouble(),
        description: (r['descr'] as String?) ?? '',
        onlyCategory: r['only_category'] as String?,
      );
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.userId,
    required this.category,
    required this.subtype,
    required this.model,
    required this.color,
    required this.plate,
  });
  final String id;
  final String userId;
  final String category;
  final String subtype;
  final String model;
  final String color;
  final String plate;

  String get title => '$model · $color';

  factory Vehicle.fromRow(Map<String, dynamic> r) => Vehicle(
        id: r['id'] as String,
        userId: r['user_id'] as String,
        category: r['category'] as String,
        subtype: r['subtype'] as String,
        model: r['model'] as String,
        color: r['color'] as String,
        plate: r['plate'] as String,
      );

  Map<String, dynamic> toRow() => {
        'id': id,
        'user_id': userId,
        'category': category,
        'subtype': subtype,
        'model': model,
        'color': color,
        'plate': plate,
      };
}

class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.name,
    this.socialName = '',
    this.useSocial = false,
    this.phone = '',
    this.role = 'cliente',
  });
  final String id;
  final String email;
  final String name;
  final String socialName;
  final bool useSocial;
  final String phone;
  final String role;

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'colaborador' || role == 'admin';

  /// Nome que aparece nas telas (nome social, se a pessoa pediu para usar).
  String get displayName => useSocial && socialName.isNotEmpty ? socialName : name;

  factory Profile.fromRow(Map<String, dynamic> r) => Profile(
        id: r['id'] as String,
        email: (r['email'] as String?) ?? '',
        name: (r['name'] as String?) ?? '',
        socialName: (r['social_name'] as String?) ?? '',
        useSocial: (r['use_social'] as bool?) ?? false,
        phone: (r['phone'] as String?) ?? '',
        role: (r['role'] as String?) ?? 'cliente',
      );
}

/// Uma linha do histórico de andamento (tabela booking_log).
class LogEntry {
  const LogEntry({required this.status, required this.at, required this.by, this.note = ''});
  final String status;
  final DateTime at;
  final String by;
  final String note;

  /// Mesmo formato de id do site, para os dois apps conviverem: idDoAgendamento-instante-status.
  String idFor(String bookingId) => '$bookingId-${at.millisecondsSinceEpoch}-$status';

  factory LogEntry.fromRow(Map<String, dynamic> r) => LogEntry(
        status: r['status'] as String,
        at: DateTime.parse(r['at'] as String),
        by: (r['by'] as String?) ?? '',
        note: (r['note'] as String?) ?? '',
      );
}

class Booking {
  const Booking({
    required this.id,
    required this.code,
    required this.userId,
    required this.vehicleId,
    required this.serviceId,
    required this.unitId,
    required this.price,
    required this.date,
    required this.time,
    required this.status,
    required this.pay,
    required this.createdAt,
    this.paid = false,
    this.paidAt,
    this.note = '',
    this.preferredStaff = '',
    this.staff,
    this.problem,
    this.arrivedAt,
    this.pixTxid,
    this.cardBrand,
    this.cardLast4,
    this.log = const [],
  });

  final String id;
  final String code;
  final String userId;
  final String vehicleId;
  final String serviceId;
  final String unitId;
  final double price;

  /// aaaa-mm-dd
  final String date;

  /// hh:mm
  final String time;
  final String status;
  final String pay;
  final bool paid;
  final DateTime? paidAt;
  final String note;
  final String preferredStaff;
  final String? staff;
  final String? problem;
  final DateTime? arrivedAt;
  final String? pixTxid;
  final String? cardBrand;
  final String? cardLast4;
  final DateTime createdAt;
  final List<LogEntry> log;

  bool get canceled => status == Status.canceled;

  /// Cancelar e reagendar só enquanto a lavagem está "Aguardando".
  bool get editable => status == Status.waiting;

  Booking copyWith({
    String? unitId,
    String? date,
    String? time,
    String? status,
    bool? paid,
    DateTime? paidAt,
    String? staff,
    String? problem,
    DateTime? arrivedAt,
    List<LogEntry>? log,
  }) =>
      Booking(
        id: id,
        code: code,
        userId: userId,
        vehicleId: vehicleId,
        serviceId: serviceId,
        unitId: unitId ?? this.unitId,
        price: price,
        date: date ?? this.date,
        time: time ?? this.time,
        status: status ?? this.status,
        pay: pay,
        createdAt: createdAt,
        paid: paid ?? this.paid,
        paidAt: paidAt ?? this.paidAt,
        note: note,
        preferredStaff: preferredStaff,
        staff: staff ?? this.staff,
        problem: problem ?? this.problem,
        arrivedAt: arrivedAt ?? this.arrivedAt,
        pixTxid: pixTxid,
        cardBrand: cardBrand,
        cardLast4: cardLast4,
        log: log ?? this.log,
      );

  factory Booking.fromRow(Map<String, dynamic> r, [List<LogEntry> log = const []]) => Booking(
        id: r['id'] as String,
        code: r['code'] as String,
        userId: r['user_id'] as String,
        vehicleId: r['vehicle_id'] as String,
        serviceId: r['service_id'] as String,
        unitId: r['unit_id'] as String,
        price: (r['price'] as num).toDouble(),
        date: r['date'] as String,
        time: (r['time'] as String).substring(0, 5),
        status: r['status'] as String,
        pay: r['pay'] as String,
        paid: (r['paid'] as bool?) ?? false,
        paidAt: _dt(r['paid_at']),
        note: (r['note'] as String?) ?? '',
        preferredStaff: (r['preferred_staff'] as String?) ?? '',
        staff: r['staff'] as String?,
        problem: r['problem'] as String?,
        arrivedAt: _dt(r['arrived_at']),
        pixTxid: r['pix_txid'] as String?,
        cardBrand: r['card_brand'] as String?,
        cardLast4: r['card_last4'] as String?,
        createdAt: DateTime.parse(r['created_at'] as String),
        log: log,
      );
}

DateTime? _dt(Object? v) => v == null ? null : DateTime.parse(v as String);

/// Dados para criar um agendamento (id, código e data de criação são gerados na hora de gravar).
class NewBooking {
  const NewBooking({
    required this.userId,
    required this.vehicleId,
    required this.serviceId,
    required this.unitId,
    required this.price,
    required this.date,
    required this.time,
    required this.pay,
    this.paid = false,
    this.note = '',
    this.preferredStaff = '',
    this.pixTxid,
  });
  final String userId;
  final String vehicleId;
  final String serviceId;
  final String unitId;
  final double price;
  final String date;
  final String time;
  final String pay;
  final bool paid;
  final String note;
  final String preferredStaff;
  final String? pixTxid;
}

/// Horário já ocupado (de qualquer cliente), sem dados de pessoas.
class TakenSlot {
  const TakenSlot(this.unitId, this.date, this.time);
  final String unitId;
  final String date;
  final String time;

  factory TakenSlot.fromRow(Map<String, dynamic> r) =>
      TakenSlot(r['unit_id'] as String, r['date'] as String, (r['time'] as String).substring(0, 5));
}

/// Reclamação, estorno, reagendamento ou Fale conosco.
class ClientRequest {
  const ClientRequest({
    required this.id,
    required this.userId,
    required this.type,
    required this.text,
    required this.status,
    required this.createdAt,
    this.bookingId,
  });
  final String id;
  final String userId;
  final String? bookingId;
  final String type;
  final String text;
  final String status;
  final DateTime createdAt;

  factory ClientRequest.fromRow(Map<String, dynamic> r) => ClientRequest(
        id: r['id'] as String,
        userId: r['user_id'] as String,
        bookingId: r['booking_id'] as String?,
        type: r['type'] as String,
        text: (r['text'] as String?) ?? '',
        status: r['status'] as String,
        createdAt: DateTime.parse(r['created_at'] as String),
      );
}
