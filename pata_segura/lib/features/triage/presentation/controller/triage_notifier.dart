import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:pata_segura/features/triage/domain/entities/triage_result.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';

part 'triage_notifier.g.dart';

@riverpod
class TriageNotifier extends _$TriageNotifier {
  @override
  FutureOr<TriageResult?> build() async {
    return null;
  }

  Future<void> analyzeImage(String base64Image) async {
    state = const AsyncValue.loading();
    try {
      final dashboardState = ref.read(petDashboardProvider).value;
      final petName = dashboardState?.selectedPet?.name ?? 'General Pet';

      final repo = ref.read(triageRepositoryProvider);
      var result = await repo.analyzePetImage(base64Image);
      
      // Enrich with timestamp and petName
      result = TriageResult(
        severity: result.severity,
        visibleSigns: result.visibleSigns,
        recommendation: result.recommendation,
        disclaimer: result.disclaimer,
        timestamp: DateTime.now(),
        petName: petName,
      );

      // Save to history
      await ref.read(triageHistoryProvider.notifier).addResult(result);
      
      state = AsyncValue.data(result);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

@riverpod
class TriageHistory extends _$TriageHistory {
  @override
  FutureOr<List<TriageResult>> build() async {
    final repo = ref.watch(triageRepositoryProvider);
    return repo.getTriageHistory();
  }

  Future<void> addResult(TriageResult result) async {
    final repo = ref.read(triageRepositoryProvider);
    await repo.saveTriageResult(result);
    ref.invalidateSelf();
  }

  Future<void> clearHistory() async {
    final repo = ref.read(triageRepositoryProvider);
    await repo.clearTriageHistory();
    ref.invalidateSelf();
  }
}
