import 'package:pata_segura/features/profile/presentation/controller/profile_notifier.dart';

abstract class ProfileRepository {
  Future<SubscriptionPlan> getUserPlan();

  Future<void> updateUserPlan(SubscriptionPlan plan);
}
