import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/auth/domain/entities/app_user.dart';
import 'package:pata_segura/features/auth/data/models/user_model.dart';
import 'package:pata_segura/features/auth/domain/usecases/login_use_case.dart';
import 'package:pata_segura/features/auth/domain/usecases/register_use_case.dart';
import 'package:pata_segura/core/di/providers.dart';

part 'auth_notifier.g.dart';

@riverpod
class Auth extends _$Auth {
  @override
  FutureOr<AppUser?> build() {
    final auth = Supabase.instance.client.auth;

    final subscription = auth.onAuthStateChange.listen((data) {
      final session = data.session;
      state = AsyncData(
        session == null ? null : UserModel.fromSupabase(session.user),
      );
    });

    ref.onDispose(subscription.cancel);

    final currentSession = auth.currentSession;
    if (currentSession == null) {
      return null;
    }

    return UserModel.fromSupabase(currentSession.user);
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final useCase = ref.read(loginUseCaseProvider);
      return await useCase.execute(email, password);
    });
  }

  Future<void> register(String email, String password, String name) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final useCase = ref.read(registerUseCaseProvider);
      return await useCase.execute(email, password, name);
    });
  }

  Future<void> logout() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).logout();
      return null;
    });
  }

  Future<void> loginWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final useCase = ref.read(loginWithGoogleUseCaseProvider);
      return await useCase.execute();
    });
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    String? password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final auth = Supabase.instance.client.auth;
      final response = await auth.updateUser(
        UserAttributes(
          email: email.trim(),
          password: (password != null && password.trim().isNotEmpty) ? password.trim() : null,
          data: {'name': name.trim()},
        ),
      );
      if (response.user == null) {
        throw Exception('Failed to update profile info');
      }
      return UserModel.fromSupabase(response.user!);
    });
  }
}