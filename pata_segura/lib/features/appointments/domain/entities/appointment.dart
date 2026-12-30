class Appointment {
  final int id;
  final String ownerId;
  final int petId;
  final DateTime appointmentDate;
  final DateTime appointmentEndTime;
  final String? notes;
  final String? preAppointmentReport;
  final String? urgency;
  final Map<String, dynamic>? agentSummary;
  final String status; // 'scheduled', 'completed', 'cancelled'
  final String? vetNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Appointment({
    required this.id,
    required this.ownerId,
    required this.petId,
    required this.appointmentDate,
    required this.appointmentEndTime,
    this.notes,
    this.preAppointmentReport,
    this.urgency,
    this.agentSummary,
    required this.status,
    this.vetNotes,
    required this.createdAt,
    required this.updatedAt,
  });
}
