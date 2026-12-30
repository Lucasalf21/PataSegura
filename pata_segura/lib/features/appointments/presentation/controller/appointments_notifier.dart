import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/appointments/presentation/controller/appointments_state.dart';

part 'appointments_notifier.g.dart';

@Riverpod(keepAlive: true)
class AppointmentsNotifier extends _$AppointmentsNotifier {
  late final appointmentRepo = ref.watch(appointmentRepositoryProvider);

  @override
  FutureOr<AppointmentsState> build() async {
    try {
      final appointments = await appointmentRepo.getAppointments();
      return AppointmentsState(appointments: appointments);
    } catch (e) {
      return AppointmentsState(errorMessage: 'Failed to load appointments: $e');
    }
  }

  Future<void> refreshAppointments() async {
    state = const AsyncValue.loading();
    try {
      final appointments = await appointmentRepo.getAppointments();
      state = AsyncValue.data(AppointmentsState(appointments: appointments));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> getAppointmentsByPetId(int petId) async {
    state = const AsyncValue.loading();
    try {
      final appointments = await appointmentRepo.getAppointmentsByPetId(petId);
      state = AsyncValue.data(AppointmentsState(appointments: appointments));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> bookAppointment({
    required int petId,
    required DateTime appointmentDate,
    String? notes,
    String? preAppointmentReport,
    String? urgency,
    Map<String, dynamic>? agentSummary,
  }) async {
    try {
      _validateAppointmentDate(appointmentDate);

      // Check for appointment conflicts (30-minute duration)
      final appointmentEndTime = appointmentDate.add(
        const Duration(minutes: 30),
      );
      final hasConflict = await appointmentRepo.hasConflictingAppointment(
        appointmentDate,
        appointmentEndTime,
      );

      if (hasConflict) {
        throw Exception(
          'This time slot is already booked. Please select a different time.',
        );
      }

      await appointmentRepo.bookAppointment({
        'pet_id': petId,
        'appointment_date': appointmentDate.toIso8601String(),
        'notes': notes,
        'pre_appointment_report': preAppointmentReport,
        'urgency': urgency,
        'agent_summary': agentSummary,
      });
      await refreshAppointments();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateAppointment({
    required int appointmentId,
    required DateTime appointmentDate,
    String? notes,
  }) async {
    try {
      _validateAppointmentDate(appointmentDate);

      // Check for appointment conflicts (excluding this appointment)
      final appointmentEndTime = appointmentDate.add(
        const Duration(minutes: 30),
      );
      final hasConflict = await appointmentRepo.hasConflictingAppointment(
        appointmentDate,
        appointmentEndTime,
        excludeId: appointmentId,
      );

      if (hasConflict) {
        throw Exception(
          'This time slot is already booked. Please select a different time.',
        );
      }

      await appointmentRepo.updateAppointment(appointmentId, {
        'appointment_date': appointmentDate.toIso8601String(),
        'appointment_end_time': appointmentEndTime.toIso8601String(),
        'notes': notes,
      });
      await refreshAppointments();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> markAppointmentCompleted(
    int appointmentId, {
    String? vetNotes,
  }) async {
    try {
      await appointmentRepo.markAppointmentCompleted(
        appointmentId,
        vetNotes: vetNotes,
      );
      await refreshAppointments();
    } catch (e, st) {
      state = AsyncValue.error(
        'Failed to mark appointment as completed: $e',
        st,
      );
    }
  }

  Future<void> cancelAppointment(int appointmentId) async {
    try {
      await appointmentRepo.cancelAppointment(appointmentId);
      await refreshAppointments();
    } catch (e, st) {
      state = AsyncValue.error('Failed to cancel appointment: $e', st);
    }
  }

  Future<void> deleteAppointment(int appointmentId) async {
    try {
      await appointmentRepo.deleteAppointment(appointmentId);
      await refreshAppointments();
    } catch (e, st) {
      state = AsyncValue.error('Failed to delete appointment: $e', st);
    }
  }

  void _validateAppointmentDate(DateTime appointmentDate) {
    final now = DateTime.now();
    final currentMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );

    if (appointmentDate.isBefore(currentMinute)) {
      throw Exception(
        'Appointments must be scheduled from the current time onwards.',
      );
    }
  }
}
