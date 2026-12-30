import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment.dart';
import 'package:pata_segura/features/appointments/domain/repositories/appointment_repository.dart';

class AppointmentRepositoryImpl implements AppointmentRepository {
  final SupabaseClient _client;
  AppointmentRepositoryImpl(this._client);

  @override
  Future<List<Appointment>> getAppointments() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('appointments')
        .select()
        .eq('owner_id', user.id)
        .order('appointment_date', ascending: true);

    return (response as List).map((json) => _mapToAppointment(json)).toList();
  }

  @override
  Future<List<Appointment>> getAppointmentsByPetId(int petId) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('appointments')
        .select()
        .eq('owner_id', user.id)
        .eq('pet_id', petId)
        .order('appointment_date', ascending: true);

    return (response as List).map((json) => _mapToAppointment(json)).toList();
  }

  @override
  Future<Appointment?> getAppointmentById(int id) async {
    try {
      final response = await _client
          .from('appointments')
          .select()
          .eq('id', id)
          .single();

      return _mapToAppointment(response);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<bool> hasConflictingAppointment(
    DateTime startTime,
    DateTime endTime, {
    int? excludeId,
  }) async {
    try {
      final query = _client
          .from('appointments')
          .select()
          .eq('status', 'scheduled')
          .lt('appointment_date', endTime.toIso8601String())
          .gt('appointment_end_time', startTime.toIso8601String());

      if (excludeId != null) {
        query.neq('id', excludeId);
      }

      final response = await query;
      return (response as List).isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<List<DateTime>> getAvailableSlots({
    required DateTime from,
    required DateTime to,
    int slotMinutes = 30,
  }) async {
    final slots = <DateTime>[];
    final now = DateTime.now();

    var day = DateTime(from.year, from.month, from.day);
    final lastDay = DateTime(to.year, to.month, to.day);

    while (!day.isAfter(lastDay)) {
      var cursor = DateTime(day.year, day.month, day.day, 9);
      final closeTime = DateTime(day.year, day.month, day.day, 18);

      while (cursor.add(Duration(minutes: slotMinutes)).isBefore(closeTime) ||
          cursor
              .add(Duration(minutes: slotMinutes))
              .isAtSameMomentAs(closeTime)) {
        final slotEnd = cursor.add(Duration(minutes: slotMinutes));
        if (!cursor.isBefore(now) &&
            !await hasConflictingAppointment(cursor, slotEnd)) {
          slots.add(cursor);
        }
        cursor = cursor.add(Duration(minutes: slotMinutes));
      }

      day = day.add(const Duration(days: 1));
    }

    return slots;
  }

  @override
  Future<void> bookAppointment(Map<String, dynamic> data) async {
    final appointmentDate = DateTime.parse(data['appointment_date'] as String);
    _validateAppointmentDate(appointmentDate);
    final appointmentEndTime = appointmentDate.add(const Duration(minutes: 30));

    data['owner_id'] = _client.auth.currentUser!.id;
    data['status'] = 'scheduled';
    data['appointment_end_time'] = appointmentEndTime.toIso8601String();
    await _client.from('appointments').insert(data);
  }

  @override
  Future<void> updateAppointment(int id, Map<String, dynamic> data) async {
    final appointmentDate = data['appointment_date'];
    if (appointmentDate is String) {
      _validateAppointmentDate(DateTime.parse(appointmentDate));
    }

    data['updated_at'] = DateTime.now().toIso8601String();
    await _client.from('appointments').update(data).eq('id', id);
  }

  @override
  Future<void> markAppointmentCompleted(int id, {String? vetNotes}) async {
    await _client
        .from('appointments')
        .update({
          'status': 'completed',
          'vet_notes': vetNotes,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);
  }

  @override
  Future<void> cancelAppointment(int id) async {
    await _client
        .from('appointments')
        .update({
          'status': 'cancelled',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);
  }

  @override
  Future<void> deleteAppointment(int id) async {
    await _client.from('appointments').delete().eq('id', id);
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

  Appointment _mapToAppointment(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] as int,
      ownerId: json['owner_id'] as String,
      petId: json['pet_id'] as int,
      appointmentDate: DateTime.parse(json['appointment_date'] as String),
      appointmentEndTime: DateTime.parse(
        json['appointment_end_time'] as String,
      ),
      notes: json['notes'] as String?,
      preAppointmentReport: json['pre_appointment_report'] as String?,
      urgency: json['urgency'] as String?,
      agentSummary: json['agent_summary'] == null
          ? null
          : Map<String, dynamic>.from(json['agent_summary'] as Map),
      status: json['status'] as String? ?? 'scheduled',
      vetNotes: json['vet_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
