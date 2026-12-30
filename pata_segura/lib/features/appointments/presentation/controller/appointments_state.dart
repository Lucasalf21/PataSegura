import 'package:pata_segura/features/appointments/domain/entities/appointment.dart';

class AppointmentsState {
  final List<Appointment> appointments;
  final bool isLoading;
  final String? errorMessage;

  AppointmentsState({
    this.appointments = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  AppointmentsState copyWith({
    List<Appointment>? appointments,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AppointmentsState(
      appointments: appointments ?? this.appointments,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
