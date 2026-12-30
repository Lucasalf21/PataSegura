import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pata_segura/features/auth/domain/entities/app_user.dart';
import 'package:pata_segura/features/auth/domain/repositories/auth_repository.dart';
import 'package:pata_segura/features/auth/data/models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final SupabaseClient _supabase;

  AuthRepositoryImpl(this._supabase);

  @override
  Future<AppUser> login(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user == null) throw Exception('User not found');
      return UserModel.fromSupabase(response.user!);
    } on AuthException catch (e) {
      throw Exception('${e.message}');
    } catch (e) {
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  @override
  Future<AppUser> register(String email, String password, String name) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );
      if (response.user == null) throw Exception('Registration failed');
      return UserModel.fromSupabase(response.user!);
    } on AuthException catch (e) {
      throw Exception('${e.message}');
    } catch (e) {
      throw Exception('Registration failed: ${e.toString()}');
    }
  }

  @override
  Future<AppUser> loginWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: dotenv.get('GOOGLE_SERVER_CLIENT_ID'),
      );

      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) throw Exception('Google SignIn cancelled');

      final googleAuth = await googleUser.authentication;
      
      final response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: googleAuth.idToken!,
        accessToken: googleAuth.accessToken!,
      );

      if (response.user == null) throw Exception('Google login failed');
      return UserModel.fromSupabase(response.user!);
    } on AuthException catch (e) {
      throw Exception('${e.message}');
    } catch (e) {
      throw Exception('Google login failed: ${e.toString()}');
    }
  }

  @override
  Future<void> logout() async {
    await _supabase.auth.signOut();
  }
}