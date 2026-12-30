import 'package:pata_segura/features/pets/domain/entities/pet.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment_recommendation.dart';

class PetDashboardState {
  final List<Pet> pets;
  final Pet? selectedPet;
  final Map<String, dynamic>? telemetry;
  final String? aiAnalysis;
  final bool isLoadingAi;
  final AppointmentRecommendation? appointmentRecommendation;
  final bool isLoadingAppointmentAgent;

  PetDashboardState({
    this.pets = const [],
    this.selectedPet,
    this.telemetry,
    this.aiAnalysis,
    this.isLoadingAi = false,
    this.appointmentRecommendation,
    this.isLoadingAppointmentAgent = false,
  });

  PetDashboardState copyWith({
    List<Pet>? pets,
    Pet? selectedPet,
    Map<String, dynamic>? telemetry,
    String? aiAnalysis,
    bool? isLoadingAi,
    AppointmentRecommendation? appointmentRecommendation,
    bool? isLoadingAppointmentAgent,
    bool clearTelemetry = false,
    bool clearAiAnalysis = false,
    bool clearAppointmentRecommendation = false,
  }) {
    return PetDashboardState(
      pets: pets ?? this.pets,
      selectedPet: selectedPet ?? this.selectedPet,
      telemetry: clearTelemetry ? null : telemetry ?? this.telemetry,
      aiAnalysis: clearAiAnalysis ? null : aiAnalysis ?? this.aiAnalysis,
      isLoadingAi: isLoadingAi ?? this.isLoadingAi,
      appointmentRecommendation: clearAppointmentRecommendation
          ? null
          : appointmentRecommendation ?? this.appointmentRecommendation,
      isLoadingAppointmentAgent:
          isLoadingAppointmentAgent ?? this.isLoadingAppointmentAgent,
    );
  }
}
