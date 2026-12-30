import 'dart:convert';

import 'package:pata_segura/features/appointments/domain/entities/appointment.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment_recommendation.dart';
import 'package:pata_segura/features/appointments/domain/repositories/appointment_repository.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';

class AppointmentAgentService {
  final AppointmentRepository _appointmentRepository;

  AppointmentAgentService(this._appointmentRepository);

  Future<AppointmentRecommendation?> evaluatePet({
    required Pet pet,
    required Map<String, dynamic>? latestTelemetry,
    required List<Map<String, dynamic>> telemetryHistory,
    required String? aiAnalysis,
  }) async {
    if (latestTelemetry == null) return null;

    final aiSignal = _extractAiSignal(aiAnalysis);
    if (aiSignal == null) return null;

    final signals = [aiSignal];

    final urgency = _resolveUrgency(signals);
    final timeframe = _timeframeForUrgency(urgency);
    final from = DateTime.now().add(const Duration(hours: 1));
    final to = DateTime.now().add(timeframe);
    final availableSlots = await _appointmentRepository.getAvailableSlots(
      from: from,
      to: to,
    );
    final history = await _appointmentRepository.getAppointmentsByPetId(pet.id);
    final report = _buildPreAppointmentReport(
      pet: pet,
      latestTelemetry: latestTelemetry,
      telemetryHistory: telemetryHistory,
      signals: signals,
      urgency: urgency,
      history: history,
    );

    return AppointmentRecommendation(
      shouldRecommendAppointment: true,
      urgency: urgency,
      reason: signals.map((signal) => signal.label).join(', '),
      preAppointmentReport: report,
      availableSlots: availableSlots.take(5).toList(),
      agentSummary: {
        'urgency': urgency,
        'signals': signals.map((signal) => signal.toJson()).toList(),
        'telemetry_window_size': telemetryHistory.length,
        'generated_at': DateTime.now().toIso8601String(),
      },
    );
  }

  _UnusualSignal? _extractAiSignal(String? aiAnalysis) {
    if (aiAnalysis == null || aiAnalysis.isEmpty) return null;

    try {
      final data = jsonDecode(aiAnalysis) as Map<String, dynamic>;
      if (data['type'] == 'ALERT') {
        final severity = data['severity']?.toString() ?? 'medium';
        final headline = data['headline']?.toString() ?? 'AI health alert';
        return _UnusualSignal(headline, severity);
      }
    } catch (_) {
      if (aiAnalysis.startsWith('[ALERT]')) {
        return _UnusualSignal('AI health alert', 'medium');
      }
    }

    return null;
  }

  String _resolveUrgency(List<_UnusualSignal> signals) {
    if (signals.any((signal) => signal.severity == 'high')) return 'high';
    if (signals.any((signal) => signal.severity == 'medium')) return 'medium';
    return 'low';
  }

  Duration _timeframeForUrgency(String urgency) {
    switch (urgency) {
      case 'high':
        return const Duration(hours: 24);
      case 'medium':
        return const Duration(days: 3);
      default:
        return const Duration(days: 7);
    }
  }

  String _buildPreAppointmentReport({
    required Pet pet,
    required Map<String, dynamic> latestTelemetry,
    required List<Map<String, dynamic>> telemetryHistory,
    required List<_UnusualSignal> signals,
    required String urgency,
    required List<Appointment> history,
  }) {
    final completedHistory =
        history
            .where((appointment) => appointment.status == 'completed')
            .toList()
          ..sort((a, b) => b.appointmentDate.compareTo(a.appointmentDate));

    final historyLines = completedHistory
        .take(4)
        .map((appointment) {
          final notes = appointment.vetNotes?.trim().isNotEmpty == true
              ? appointment.vetNotes
              : appointment.notes;
          return '- ${_formatDate(appointment.appointmentDate)}: '
              '${notes?.trim().isNotEmpty == true ? notes : 'No notes recorded.'}';
        })
        .join('\n');

    final latestLines = [
      _formatTelemetryLine(
        'Heart rate',
        _readFirstValue(latestTelemetry, const ['heart_rate', 'hr']),
      ),
      _formatTelemetryLine(
        'Temperature',
        _readFirstValue(latestTelemetry, const ['temperature', 'temp']),
      ),
      _formatTelemetryLine(
        'Activity',
        _readFirstValue(latestTelemetry, const [
          'activity',
          'activity_state',
          'activity_status',
        ]),
      ),
    ].whereType<String>().join('\n');

    final recentTrend = _summarizeRecentTrend(telemetryHistory);
    final signalLines = signals
        .map((signal) => '- ${signal.label} (${signal.severity})')
        .join('\n');

    return '''
Pre-Appointment Report

Pet
- Name: ${pet.name}
- Species: ${pet.animalType}
- Breed: ${pet.breed}
- Age: ${pet.age?.toString() ?? 'Unknown'}
- Weight: ${pet.weight?.toStringAsFixed(1) ?? 'Unknown'} kg

Reason for Appointment
$signalLines

Urgency
- $urgency

Latest Telemetry
${latestLines.isEmpty ? '- No relevant latest telemetry available.' : latestLines}

Recent Telemetry Trend
$recentTrend

Clinical History
${historyLines.isEmpty ? '- No completed appointments with notes found.' : historyLines}

Suggested Vet Focus
- Review cardiovascular signs, temperature, stress, activity, sleep, appetite, hydration, pain, coughing, vomiting, and recent routine changes.
- Compare the current telemetry with the pet's normal baseline.
- This report is preliminary support for the consultation, not a diagnosis.
''';
  }

  String _summarizeRecentTrend(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return '- No recent telemetry history available.';

    final heartRates = history
        .map((row) => _readNumber(row, const ['heart_rate', 'hr']))
        .whereType<double>()
        .toList();
    final temperatures = history
        .map((row) => _readNumber(row, const ['temperature', 'temp']))
        .whereType<double>()
        .toList();

    final lines = <String>['- Samples reviewed: ${history.length}'];
    if (heartRates.isNotEmpty) {
      lines.add('- Heart rate average: ${_average(heartRates).round()} bpm');
    }
    if (temperatures.isNotEmpty) {
      lines.add(
        '- Temperature average: ${_average(temperatures).toStringAsFixed(1)} C',
      );
    }

    return lines.join('\n');
  }

  double? _readNumber(Map<String, dynamic> row, List<String> keys) {
    for (final key in keys) {
      final value = row[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  Object? _readFirstValue(Map<String, dynamic> row, List<String> keys) {
    for (final key in keys) {
      final value = row[key];
      if (value != null) return value;
    }
    return null;
  }

  String? _formatTelemetryLine(String label, Object? value) {
    if (value == null) return null;
    return '- $label: $value';
  }

  double _average(List<double> values) =>
      values.reduce((a, b) => a + b) / values.length;

  String _formatDate(DateTime date) =>
      '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
}

class _UnusualSignal {
  final String label;
  final String severity;

  const _UnusualSignal(this.label, this.severity);

  Map<String, dynamic> toJson() => {'label': label, 'severity': severity};
}
