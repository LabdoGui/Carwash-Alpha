// Carwash — lib/modelos.dart
// Os dados do app: clientes, veículos, agendamentos (com histórico), reservas de horário e solicitações.
// Os nomes dos campos são os mesmos da versão web (e de docs/BANCO-DE-DADOS.md), então o JSON é igual.

int? _int(Object? v) => v == null ? null : (v as num).toInt();
String _str(Object? v) => v == null ? '' : v.toString();
String? _strN(Object? v) => v == null || v == '' ? null : v.toString();

/// Remove do mapa as chaves com valor nulo (o JSON fica igual ao da versão web).
Map<String, Object?> _limpo(Map<String, Object?> m) => m..removeWhere((k, v) => v == null);

class Usuario {
  String id, name, socialName, email, phone;
  bool useSocial;
  String? hash, termsV, role;
  int? termsAt, createdAt;
  bool demo;
  Usuario({
    required this.id,
    required this.name,
    this.socialName = '',
    this.useSocial = false,
    required this.email,
    this.phone = '',
    this.hash,
    this.termsAt,
    this.termsV,
    this.createdAt,
    this.role,
    this.demo = false,
  });
  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
    id: _str(j['id']),
    name: _str(j['name']),
    socialName: _str(j['socialName']),
    useSocial: j['useSocial'] == true,
    email: _str(j['email']),
    phone: _str(j['phone']),
    hash: _strN(j['hash']),
    termsAt: _int(j['termsAt']),
    termsV: _strN(j['termsV']),
    createdAt: _int(j['createdAt']),
    role: _strN(j['role']),
    demo: j['demo'] == true,
  );
  Map<String, Object?> toJson() => _limpo({
    'id': id,
    'name': name,
    'socialName': socialName,
    'useSocial': useSocial,
    'email': email,
    'phone': phone,
    'hash': hash,
    'termsAt': termsAt,
    'termsV': termsV,
    'createdAt': createdAt,
    'role': role,
    'demo': demo ? true : null,
  });

  /// Nome mostrado no app: o nome social, se a pessoa escolheu usá-lo.
  String get dispName => useSocial && socialName.isNotEmpty ? socialName : name;
}

class Veiculo {
  String id, userId, cat, sub, model, color, plate;
  bool demo;
  Veiculo({
    required this.id,
    required this.userId,
    required this.cat,
    required this.sub,
    required this.model,
    required this.color,
    required this.plate,
    this.demo = false,
  });
  factory Veiculo.fromJson(Map<String, dynamic> j) => Veiculo(
    id: _str(j['id']),
    userId: _str(j['userId']),
    cat: _str(j['cat']),
    sub: _str(j['sub']),
    model: _str(j['model']),
    color: _str(j['color']),
    plate: _str(j['plate']),
    demo: j['demo'] == true,
  );
  Map<String, Object?> toJson() => _limpo({
    'id': id,
    'userId': userId,
    'cat': cat,
    'sub': sub,
    'model': model,
    'color': color,
    'plate': plate,
    'demo': demo ? true : null,
  });
}

/// Uma linha do histórico do agendamento.
class Registro {
  String st, by, note;
  int at;
  Registro({required this.st, required this.at, required this.by, this.note = ''});
  factory Registro.fromJson(Map<String, dynamic> j) =>
      Registro(st: _str(j['st']), at: _int(j['at']) ?? 0, by: _str(j['by']), note: _str(j['note']));
  Map<String, Object?> toJson() => {'st': st, 'at': at, 'by': by, 'note': note};
}

class Agendamento {
  String id, code, userId, vehicleId, serviceId, unit, date, time, obs, pref, status, pay;
  double price;
  List<Registro> log;
  String? staff, problem, pixTxid, cardBrand, cardLast4;
  int? arrivedAt, paidAt, createdAt;
  bool paid, demo;
  Agendamento({
    required this.id,
    required this.code,
    required this.userId,
    required this.vehicleId,
    required this.serviceId,
    required this.price,
    required this.unit,
    required this.date,
    required this.time,
    this.obs = '',
    this.pref = '',
    this.status = 'Aguardando',
    List<Registro>? log,
    this.staff,
    this.problem,
    this.arrivedAt,
    required this.pay,
    this.paid = false,
    this.paidAt,
    this.pixTxid,
    this.cardBrand,
    this.cardLast4,
    this.createdAt,
    this.demo = false,
  }) : log = log ?? [];
  factory Agendamento.fromJson(Map<String, dynamic> j) => Agendamento(
    id: _str(j['id']),
    code: _str(j['code']),
    userId: _str(j['userId']),
    vehicleId: _str(j['vehicleId']),
    serviceId: _str(j['serviceId']),
    price: (j['price'] as num? ?? 0).toDouble(),
    unit: _str(j['unit']),
    date: _str(j['date']),
    time: _str(j['time']),
    obs: _str(j['obs']),
    pref: _str(j['pref']),
    status: _str(j['status']),
    log: ((j['log'] as List?) ?? []).map((e) => Registro.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    staff: _strN(j['staff']),
    problem: _strN(j['problem']),
    arrivedAt: _int(j['arrivedAt']),
    pay: _str(j['pay']),
    paid: j['paid'] == true,
    paidAt: _int(j['paidAt']),
    pixTxid: _strN(j['pixTxid']),
    cardBrand: _strN(j['cardBrand']),
    cardLast4: _strN(j['cardLast4']),
    createdAt: _int(j['createdAt']),
    demo: j['demo'] == true,
  );
  Map<String, Object?> toJson() => _limpo({
    'id': id,
    'code': code,
    'userId': userId,
    'vehicleId': vehicleId,
    'serviceId': serviceId,
    'price': price,
    'unit': unit,
    'date': date,
    'time': time,
    'obs': obs,
    'pref': pref,
    'status': status,
    'log': log.map((e) => e.toJson()).toList(),
    'staff': staff,
    'problem': problem,
    'arrivedAt': arrivedAt,
    'pay': pay,
    'paid': paid,
    'paidAt': paidAt,
    'pixTxid': pixTxid,
    'cardBrand': cardBrand,
    'cardLast4': cardLast4,
    'createdAt': createdAt,
    'demo': demo ? true : null,
  });
}

/// Reserva temporária de horário (15 minutos) enquanto o cliente paga.
class Reserva {
  String id, unit, date, time, userId;
  int exp;
  Reserva({required this.id, required this.unit, required this.date, required this.time, required this.userId, required this.exp});
  factory Reserva.fromJson(Map<String, dynamic> j) => Reserva(
    id: _str(j['id']),
    unit: _str(j['unit']),
    date: _str(j['date']),
    time: _str(j['time']),
    userId: _str(j['userId']),
    exp: _int(j['exp']) ?? 0,
  );
  Map<String, Object?> toJson() => {'id': id, 'unit': unit, 'date': date, 'time': time, 'userId': userId, 'exp': exp};
}

/// Reclamação, estorno, reagendamento ou Fale conosco.
class Solicitacao {
  String id, userId, code, type, text, status, unit;
  String? bookingId;
  int at;
  int? doneAt;
  bool demo;
  Solicitacao({
    required this.id,
    this.bookingId,
    required this.userId,
    this.code = '',
    required this.type,
    this.text = '',
    required this.at,
    this.status = 'Em análise',
    this.unit = '',
    this.doneAt,
    this.demo = false,
  });
  factory Solicitacao.fromJson(Map<String, dynamic> j) => Solicitacao(
    id: _str(j['id']),
    bookingId: _strN(j['bookingId']),
    userId: _str(j['userId']),
    code: _str(j['code']),
    type: _str(j['type']),
    text: _str(j['text']),
    at: _int(j['at']) ?? 0,
    status: _str(j['status']),
    unit: _str(j['unit']),
    doneAt: _int(j['doneAt']),
    demo: j['demo'] == true,
  );
  Map<String, Object?> toJson() => _limpo({
    'id': id,
    'bookingId': bookingId,
    'userId': userId,
    'code': code,
    'type': type,
    'text': text,
    'at': at,
    'status': status,
    'unit': unit,
    'doneAt': doneAt,
    'demo': demo ? true : null,
  });
}

/// Todos os dados guardados (o "banco" do aparelho).
class Banco {
  List<Usuario> users;
  List<Veiculo> vehicles;
  List<Agendamento> bookings;
  List<Reserva> holds;
  List<Solicitacao> requests;

  /// Reservado para cartões de demonstração (não guarda número completo).
  List<Object?> cards;
  Banco({
    List<Usuario>? users,
    List<Veiculo>? vehicles,
    List<Agendamento>? bookings,
    List<Reserva>? holds,
    List<Solicitacao>? requests,
    List<Object?>? cards,
  }) : users = users ?? [],
       vehicles = vehicles ?? [],
       bookings = bookings ?? [],
       holds = holds ?? [],
       requests = requests ?? [],
       cards = cards ?? [];

  static List<T> _lista<T>(Object? v, T Function(Map<String, dynamic>) f) =>
      ((v as List?) ?? []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

  factory Banco.fromJson(Map<String, dynamic> j) => Banco(
    users: _lista(j['users'], Usuario.fromJson),
    vehicles: _lista(j['vehicles'], Veiculo.fromJson),
    bookings: _lista(j['bookings'], Agendamento.fromJson),
    holds: _lista(j['holds'], Reserva.fromJson),
    requests: _lista(j['requests'], Solicitacao.fromJson),
    cards: List<Object?>.from((j['cards'] as List?) ?? []),
  );
  Map<String, Object?> toJson() => {
    'users': users.map((e) => e.toJson()).toList(),
    'vehicles': vehicles.map((e) => e.toJson()).toList(),
    'bookings': bookings.map((e) => e.toJson()).toList(),
    'cards': cards,
    'holds': holds.map((e) => e.toJson()).toList(),
    'requests': requests.map((e) => e.toJson()).toList(),
  };

  Usuario? userById(String? id) => _achar(users, (u) => u.id == id);
  Veiculo? vehById(String? id) => _achar(vehicles, (v) => v.id == id);
  Agendamento? bookingById(String? id) => _achar(bookings, (b) => b.id == id);
}

T? _achar<T>(Iterable<T> l, bool Function(T) f) {
  for (final x in l) {
    if (f(x)) return x;
  }
  return null;
}

/// Primeiro item que atende ao teste, ou null.
T? achar<T>(Iterable<T> l, bool Function(T) f) => _achar(l, f);
