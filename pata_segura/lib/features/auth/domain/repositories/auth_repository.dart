import 'package:pata_segura/features/auth/domain/entities/app_user.dart';

abstract class AuthRepository {
  Future<AppUser> login(String email, String password);
  Future<AppUser> register(String email, String password, String name);
  Future<AppUser> loginWithGoogle();
  Future<void> logout();
}