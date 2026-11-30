import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/repository.dart';

/// Dados em memória que as telas mostram. Atualiza sozinho de tempos em tempos
/// (cliente vê o andamento da lavagem; equipe vê os agendamentos novos).
class AppStore extends ChangeNotifier {
  AppStore(this.repo, {this.pollEvery = const Duration(seconds: 15)});
  final CarwashRepository repo;
  final Duration? pollEvery;

  List<UnitInfo> units = [];
  List<ServiceItem> services = [];
  List<Vehicle> vehicles = [];
  List<Booking> bookings = [];
  List<TakenSlot> taken = [];
  List<Profile> clients = [];
  List<ClientRequest> requests = [];

  bool loading = false;
  String? error;
  Profile? _me;
  Timer? _timer;

  UnitInfo? unitById(String id) => units.where((u) => u.id == id).firstOrNull;
  ServiceItem? serviceById(String id) => services.where((s) => s.id == id).firstOrNull;
  Vehicle? vehicleById(String id) => vehicles.where((v) => v.id == id).firstOrNull;
  Profile? clientById(String id) => clients.where((c) => c.id == id).firstOrNull;
  Booking? bookingById(String id) => bookings.where((b) => b.id == id).firstOrNull;
  Booking? bookingByCode(String code) {
    final c = code.trim().toUpperCase();
    return bookings.where((b) => b.code == c).firstOrNull;
  }

  /// Chamado depois do login.
  Future<void> start(Profile me) async {
    _me = me;
    await refresh(showLoading: true);
    _timer?.cancel();
    if (pollEvery != null) _timer = Timer.periodic(pollEvery!, (_) => refresh());
  }

  Future<void> refresh({bool showLoading = false}) async {
    final me = _me;
    if (me == null) return;
    if (showLoading) {
      loading = true;
      notifyListeners();
    }
    try {
      final r = await Future.wait<Object>([
        repo.units(),
        repo.services(),
        repo.vehicles(),
        repo.bookings(),
        me.isStaff ? Future.value(<TakenSlot>[]) : repo.takenSlots(),
        me.isStaff ? repo.clients() : Future.value(<Profile>[]),
        me.isStaff ? repo.requests() : Future.value(<ClientRequest>[]),
      ]);
      units = r[0] as List<UnitInfo>;
      services = r[1] as List<ServiceItem>;
      vehicles = r[2] as List<Vehicle>;
      bookings = r[3] as List<Booking>;
      taken = r[4] as List<TakenSlot>;
      clients = r[5] as List<Profile>;
      requests = r[6] as List<ClientRequest>;
      error = null;
    } catch (e) {
      error = e is AppFailure ? e.message : 'Não foi possível carregar os dados. Puxe a tela para tentar de novo.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void clear() {
    _timer?.cancel();
    _me = null;
    units = [];
    services = [];
    vehicles = [];
    bookings = [];
    taken = [];
    clients = [];
    requests = [];
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
