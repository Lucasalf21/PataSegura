import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/profile/domain/repositories/profile_repository.dart';
import 'package:pata_segura/features/profile/presentation/controller/profile_notifier.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final SupabaseClient _client;

  ProfileRepositoryImpl(this._client);

  @override
  Future<SubscriptionPlan> getUserPlan() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return SubscriptionPlan.basic;
    }

    try {
      final response = await _client
          .from('profiles')
          .select('plan')
          .eq('id', user.id)
          .single();

      final planString = response['plan'] as String;
      return _stringToPlan(planString);
    } catch (e) {
      return SubscriptionPlan.basic;
    }
  }

  @override
  Future<void> updateUserPlan(SubscriptionPlan plan) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      await _client.from('profiles').update({
        'plan': _planToString(plan),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', user.id);
    } catch (e) {
      rethrow;
    }
  }

  SubscriptionPlan _stringToPlan(String plan) {
    return switch (plan) {
      'basic' => SubscriptionPlan.basic,
      'plus' => SubscriptionPlan.plus,
      'premium' => SubscriptionPlan.premium,
      _ => SubscriptionPlan.plus,
    };
  }

  String _planToString(SubscriptionPlan plan) {
    return switch (plan) {
      SubscriptionPlan.basic => 'basic',
      SubscriptionPlan.plus => 'plus',
      SubscriptionPlan.premium => 'premium',
    };
  }
}
