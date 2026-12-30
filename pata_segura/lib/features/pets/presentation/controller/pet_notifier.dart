import 'dart:async';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_dashboard_state.dart';
import 'package:pata_segura/data/remote/supabase_service.dart';
import 'package:pata_segura/features/auth/presentation/controller/auth_notifier.dart';
import 'package:pata_segura/features/appointments/data/services/appointment_agent_service.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment_recommendation.dart';
part 'pet_notifier.g.dart';

@riverpod
class PetDashboard extends _$PetDashboard {
  // Track which pets are currently being analyzed to prevent concurrent API calls
  final Set<String> _analysisInProgress = {};
  static int? _lastSelectedPetId;

  @override
  FutureOr<PetDashboardState> build() async {
    final authState = ref.watch(authProvider);
    if (authState.isLoading || authState.value == null) {
      _lastSelectedPetId = null;
      return PetDashboardState();
    }

    final previousSelectedPetId =
        _lastSelectedPetId ?? state.value?.selectedPet?.id;
    final petRepo = ref.watch(petRepositoryProvider);
    final pets = await petRepo.getPets();

    if (pets.isEmpty) {
      _lastSelectedPetId = null;
      return PetDashboardState();
    }

    final selectedPet = pets.firstWhere(
      (pet) => pet.id == previousSelectedPetId,
      orElse: () => pets.first,
    );
    _lastSelectedPetId = selectedPet.id;
    final initialState = PetDashboardState(
      pets: pets,
      selectedPet: selectedPet,
    );

    // Load telemetry asynchronously without blocking the build
    unawaited(loadTelemetry(selectedPet));

    return initialState;
  }

  Future<void> loadTelemetry(Pet pet) async {
    if (pet.telemetryDogId == null) return;

    final telemetry = await SupabaseService.getLatestTelemetry(
      pet.telemetryDogId!,
    );
    state = AsyncData(state.value!.copyWith(telemetry: telemetry));

    // Skip if already analyzing this pet - prevents duplicate API calls
    if (_analysisInProgress.contains(pet.telemetryDogId)) {
      return;
    }

    await _analyzeHealth(pet, telemetry);
  }

  Future<void> _analyzeHealth(Pet pet, Map<String, dynamic>? telemetry) async {
    if (telemetry == null || pet.telemetryDogId == null) return;

    // Mark this pet as being analyzed
    _analysisInProgress.add(pet.telemetryDogId!);

    try {
      state = AsyncData(
        state.value!.copyWith(
          isLoadingAi: true,
          isLoadingAppointmentAgent: true,
          clearAppointmentRecommendation: true,
        ),
      );

      final analysis = await ref
          .read(healthRepositoryProvider)
          .analyzePetHealth(pet.telemetryDogId!, {
            'name': pet.name,
            'breed': pet.breed,
          });

      final recommendation = await _evaluateAppointmentRecommendation(
        pet,
        telemetry,
        analysis,
      );

      state = AsyncData(
        state.value!.copyWith(
          aiAnalysis: analysis,
          isLoadingAi: false,
          appointmentRecommendation: recommendation,
          isLoadingAppointmentAgent: false,
          clearAppointmentRecommendation: recommendation == null,
        ),
      );
    } finally {
      // Remove from in-progress set when done
      _analysisInProgress.remove(pet.telemetryDogId!);
    }
  }

  Future<AppointmentRecommendation?> _evaluateAppointmentRecommendation(
    Pet pet,
    Map<String, dynamic>? telemetry,
    String? analysis,
  ) async {
    if (telemetry == null || pet.telemetryDogId == null) return null;

    try {
      final history = await SupabaseService.getTelemetryHistory(
        pet.telemetryDogId!,
      );
      final service = AppointmentAgentService(
        ref.read(appointmentRepositoryProvider),
      );
      final recommendation = await service.evaluatePet(
        pet: pet,
        latestTelemetry: telemetry,
        telemetryHistory: history,
        aiAnalysis: analysis,
      );
      return recommendation;
    } catch (_) {
      return null;
    }
  }

  void preselectPetId(int id) {
    _lastSelectedPetId = id;
  }

  Future<void> selectPet(Pet pet) async {
    if (state.value?.selectedPet?.id == pet.id) return;

    _lastSelectedPetId = pet.id;
    state = AsyncData(
      state.value!.copyWith(
        selectedPet: pet,
        clearTelemetry: true,
        clearAiAnalysis: true,
        clearAppointmentRecommendation: true,
      ),
    );
    await loadTelemetry(pet);
  }
}

@riverpod
class BottomNavIndex extends _$BottomNavIndex {
  @override
  int build() => 0;

  void setIndex(int index) {
    state = index;
  }
}
