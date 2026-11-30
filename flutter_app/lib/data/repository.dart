import 'models.dart';

/// Erro com texto pronto para mostrar ao usuário.
class AppFailure implements Exception {
  AppFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Outra pessoa pegou o horário primeiro.
class SlotTakenException extends AppFailure {
  SlotTakenException() : super('Esse horário acabou de ser ocupado por outra pessoa. Escolha outro.');
}

/// Tudo o que o app lê e grava no banco. A versão real fala com o Supabase
/// (supabase_repository.dart); os testes usam uma versão em memória.
abstract class CarwashRepository {
  Future<List<UnitInfo>> units();
  Future<List<ServiceItem>> services();

  Future<List<Vehicle>> vehicles();
  Future<void> addVehicle(Vehicle v);
  Future<void> deleteVehicle(String id);

  /// Cliente: os próprios. Equipe: todos.
  Future<List<Booking>> bookings();
  Future<List<TakenSlot>> takenSlots();

  /// Reserva o horário por [AppConfig.holdMinutes] minutos (troca a reserva anterior da pessoa).
  Future<void> placeHold({required String userId, required String unitId, required String date, required String time});
  Future<void> releaseHolds(String userId);

  Future<Booking> createBooking(NewBooking n);
  Future<void> cancelBooking(Booking b);
  Future<void> reschedule(Booking b, {required String unitId, required String date, required String time});

  /// Colaborador ou admin muda o andamento. [by] = nome do colaborador ou "Administrador".
  Future<void> updateStatus(Booking b, String status, {required String by, String note = ''});
  Future<void> confirmPix(Booking b, {required String by});

  Future<List<Profile>> clients();
  Future<void> addRequest({required String userId, String? bookingId, required String type, required String text});
  Future<List<ClientRequest>> requests();
}
