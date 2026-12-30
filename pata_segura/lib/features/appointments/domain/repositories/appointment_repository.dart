import 'package:pata_segura/features/appointments/domain/entities/appointment.dart';

abstract class AppointmentRepository {
  Future<List<Appointment>> getAppointments();

  Future<List<Appointment>> getAppointmentsByPetId(int petId);

  Future<Appointment?> getAppointmentById(int id);

  Future<bool> hasConflictingAppointment(
    DateTime startTime,
    DateTime endTime, {
    int? excludeId,
  });

  Future<List<DateTime>> getAvailableSlots({
    required DateTime from,
    required DateTime to,
    int slotMinutes = 30,
  });

  Future<void> bookAppointment(Map<String, dynamic> data);

  Future<void> updateAppointment(int id, Map<String, dynamic> data);

  Future<void> markAppointmentCompleted(int id, {String? vetNotes});

  Future<void> cancelAppointment(int id);

  Future<void> deleteAppointment(int id);
}
