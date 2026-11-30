import 'package:flutter/foundation.dart';

import '../core/config.dart';

/// Escolhas do cliente enquanto monta o agendamento.
class BookingDraft extends ChangeNotifier {
  String? vehicleId;
  String? serviceId;
  String? unitId;
  String? date;
  String? time;
  String note = '';
  String preferredStaff = '';
  String pay = Pay.local;

  void setVehicle(String? v) {
    vehicleId = v;
    serviceId = null; // alguns serviços só valem para carro
    notifyListeners();
  }

  void setService(String? s) {
    serviceId = s;
    notifyListeners();
  }

  void setUnit(String? u) {
    unitId = u;
    time = null;
    notifyListeners();
  }

  void setDate(String d) {
    date = d;
    time = null;
    notifyListeners();
  }

  void setTime(String? t) {
    time = t;
    notifyListeners();
  }

  void setPay(String p) {
    pay = p;
    notifyListeners();
  }

  void reset() {
    vehicleId = serviceId = unitId = date = time = null;
    note = preferredStaff = '';
    pay = Pay.local;
    notifyListeners();
  }
}
