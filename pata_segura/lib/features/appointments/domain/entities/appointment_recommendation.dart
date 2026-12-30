class AppointmentRecommendation {
  final bool shouldRecommendAppointment;
  final String urgency;
  final String reason;
  final String preAppointmentReport;
  final List<DateTime> availableSlots;
  final Map<String, dynamic> agentSummary;

  const AppointmentRecommendation({
    required this.shouldRecommendAppointment,
    required this.urgency,
    required this.reason,
    required this.preAppointmentReport,
    required this.availableSlots,
    required this.agentSummary,
  });

  bool get hasAvailableSlot => availableSlots.isNotEmpty;

  DateTime? get suggestedSlot =>
      availableSlots.isEmpty ? null : availableSlots.first;
}
