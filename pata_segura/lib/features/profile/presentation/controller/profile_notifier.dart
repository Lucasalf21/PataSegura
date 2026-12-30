import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:pata_segura/core/di/providers.dart';

part 'profile_notifier.g.dart';

enum SubscriptionPlan {
  basic(
    name: 'Basic',
    description: '2 Sensors + Manual Claims',
    price: 'EUR 9.99/month',
  ),
  plus(
    name: 'Plus',
    description: '4 Sensors + TeleVet Chat',
    price: 'EUR 14.99/month',
  ),
  premium(
    name: 'Premium',
    description: '5 Sensors + GPS + Vet Copilot',
    price: 'EUR 24.99/month',
  );

  final String name;
  final String description;
  final String price;

  const SubscriptionPlan({
    required this.name,
    required this.description,
    required this.price,
  });
}

@riverpod
class CurrentPlan extends _$CurrentPlan {
  @override
  Future<SubscriptionPlan> build() async {
    final profileRepo = ref.watch(profileRepositoryProvider);
    try {
      return await profileRepo.getUserPlan();
    } catch (e) {
      return SubscriptionPlan.basic;
    }
  }

  Future<void> setPlan(SubscriptionPlan plan) async {
    final profileRepo = ref.read(profileRepositoryProvider);
    try {
      state = const AsyncValue.loading();
      await profileRepo.updateUserPlan(plan);
      state = AsyncValue.data(plan);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }
}
