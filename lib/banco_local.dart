// Carwash — lib/banco_local.dart
// Onde os dados ficam guardados (no aparelho, com shared_preferences) e o estado da tela atual.
// ignore_for_file: non_constant_identifier_names, constant_identifier_names
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'banco_supabase.dart';
import 'config.dart';
import 'modelos.dart';

/// Com o Supabase ligado, o cache fica em outra chave para não misturar com os dados do modo local.
const KEY = supabaseUrl != '' && supabaseKey != '' ? 'carwash.sb1' : 'carwash.v1';

late SharedPreferences prefs;

/// Os dados que persistem (clientes, veículos, agendamentos, reservas e solicitações).
Banco D = Banco();

/// Último JSON gravado/lido: serve para perceber mudanças feitas em outra aba (versão web).
String? snapDB;

Banco loadDB() {
  try {
    final s = prefs.getString(KEY);
    snapDB = s;
    if (s != null) {
      final j = jsonDecode(s);
      if (j is Map && j['users'] != null) return Banco.fromJson(Map<String, dynamic>.from(j));
    }
  } catch (_) {}
  return Banco();
}

/// Grava os dados no aparelho e, com o Supabase ligado, agenda o envio da mudança para o servidor.
void save() {
  saveLocal();
  sbSchedule();
}

void saveLocal() {
  try {
    final s = jsonEncode(D.toJson());
    snapDB = s;
    prefs.setString(KEY, s);
  } catch (_) {}
}

/// Na versão web, relê o armazenamento (outra aba pode ter mudado os dados). Devolve true se mudou.
Future<bool> recarregarSeMudou() async {
  if (!kIsWeb) return false;
  final antes = snapDB;
  try {
    await prefs.reload();
  } catch (_) {
    return false;
  }
  // se este app gravou algo enquanto relia, o que foi lido já é velho: o nosso vale
  if (snapDB != antes) return false;
  final s = prefs.getString(KEY);
  if (s == null || s == snapDB) return false;
  D = loadDB();
  return true;
}

/* ============ estado da tela (não é salvo) ============ */
class Rascunho {
  String? vehicleId, serviceId, unit, date, time, pay;
  String obs, pref;
  Rascunho({this.vehicleId, this.serviceId, this.unit, this.date, this.time, this.obs = '', this.pref = ''});
}

/// Formulário de veículo (mantém o que foi digitado entre uma tela e outra).
class FormVeiculo {
  String cat = 'Carro', sub = 'Sedan', model = '', color = '', plate = '';
}

class EstadoColaborador {
  String code = '', ptxt = '';
  String? id;
  bool prob = false;
}

class FiltroAdmin {
  String q = '', unit = '', status = '';
  int limit = 12;
}

class EstadoLocal {
  String id, tab;
  int i, scene;
  EstadoLocal(this.id, {this.tab = 'fotos', this.i = 0, this.scene = 0});
}

class EstadoPix {
  final String txid, payload;
  final int expires, total;
  EstadoPix(this.txid, this.payload, this.expires, this.total);
}

class EstadoTela {
  String screen = 'login';
  String staffName = '';

  /// Aceite das regras no cadastro: null, 'yes' ou 'no'.
  String? terms;

  /// Id do agendamento sendo reagendado.
  String? resched;
  String? userId;
  Usuario? _userCache;
  bool adminOk = false, staffOk = false;
  EstadoColaborador staff = EstadoColaborador();
  Rascunho draft = Rascunho();
  FormVeiculo gv = FormVeiculo();
  bool showForm = false;
  EstadoPix? pix;
  String? lastId;
  FiltroAdmin adm = FiltroAdmin();

  /// true = "Nossas unidades" (fora do agendamento).
  bool browse = false;
  EstadoLocal? place;

  /// Conta as trocas de tela (cada tela nova começa do topo).
  int nav = 0;

  /// O cliente logado (sempre o objeto atual de D, mesmo depois de sincronizar com o servidor).
  Usuario? get user => userId == null ? null : (D.userById(userId) ?? _userCache);
  set user(Usuario? u) {
    userId = u?.id;
    _userCache = u;
  }

  Agendamento? get last => D.bookingById(lastId);
}

final EstadoTela S = EstadoTela();
