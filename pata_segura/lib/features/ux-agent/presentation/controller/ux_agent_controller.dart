import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/ux-agent/domain/entities/underwriting_policy_quote.dart';

part 'ux_agent_controller.g.dart';

class AutoRunUxAgentNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setFlag(bool value) {
    state = value;
  }
}

final autoRunUxAgentProvider = NotifierProvider<AutoRunUxAgentNotifier, bool>(AutoRunUxAgentNotifier.new);

class UXAgentState {
  final UnderwritingPolicyQuote? latestQuote;
  final bool isLoading;
  final String? error;

  const UXAgentState({
    this.latestQuote,
    this.isLoading = false,
    this.error,
  });

  factory UXAgentState.initial() => const UXAgentState();

  UXAgentState copyWith({
    UnderwritingPolicyQuote? latestQuote,
    bool? isLoading,
    String? error,
  }) {
    return UXAgentState(
      latestQuote: latestQuote ?? this.latestQuote,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

@riverpod
Future<List<UnderwritingPolicyQuote>> underwritingHistory(Ref ref, int petId) async {
  final repository = ref.watch(underwritingRepositoryProvider);
  return repository.fetchAssessmentHistory(petId: petId);
}

@riverpod
class UnderwritingController extends _$UnderwritingController {
  @override
  UXAgentState build() => UXAgentState.initial();

  Future<void> generatePolicyQuote(int petId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final repository = ref.read(underwritingRepositoryProvider);
      final quote = await repository.generatePolicyQuote(petId: petId);
      state = state.copyWith(latestQuote: quote, isLoading: false);
      ref.invalidate(underwritingHistoryProvider(petId));
    } catch (error) {
      state = state.copyWith(isLoading: false, error: error.toString());
    }
  }

  void clear() {
    state = UXAgentState.initial();
  }
}