import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

final supabase = Supabase.instance.client;

class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: dotenv.get('SUPABASE_URL'),
      anonKey: dotenv.get('SUPABASE_ANON_KEY'),
    );
  }

  // Login com autenticação nativa Supabase
  static Future<AuthResponse> login(String email, String password) async {
    return await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Register com autenticação nativa Supabase
  static Future<AuthResponse> register(
    String email,
    String password,
    String name,
  ) async {
    final authResponse = await supabase.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );

    return authResponse;
  }

  // Logout
  static Future<void> logout() async {
    await supabase.auth.signOut();
  }

  // Obter utilizador atual
  static User? getCurrentUser() {
    return supabase.auth.currentUser;
  }

  // Obter sessão atual
  static Session? getCurrentSession() {
    return supabase.auth.currentSession;
  }

  // Login com Google
  static Future<AuthResponse> loginWithGoogle() async {
    final GoogleSignIn googleSignIn = GoogleSignIn(
      serverClientId: dotenv.get('GOOGLE_SERVER_CLIENT_ID'),
    );

    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw Exception('Google SignIn cancelado');
    }

    final googleAuth = await googleUser.authentication;
    final accessToken = googleAuth.accessToken;
    final idToken = googleAuth.idToken;

    if (accessToken == null || idToken == null) {
      throw Exception('Falha ao obter tokens do Google');
    }

    return await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  static Future<List<Map<String, dynamic>>> getPets() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('No authenticated user');
    }

    final response = await supabase
        .from('pets')
        .select()
        .eq('owner_id', user.id)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  static Future<Map<String, dynamic>?> getLatestTelemetry(String dogId) async {
    List<dynamic> response;

    try {
      // "Last available data" means newest row stored for this dog.
      response = await supabase
          .from('dog_telemetry')
          .select()
          .eq('dog_id', dogId)
          .order('created_at', ascending: false)
          .limit(1);
    } catch (_) {
      // Fallback for schemas without created_at.
      response = await supabase
          .from('dog_telemetry')
          .select()
          .eq('dog_id', dogId)
          .order('event_timestamp', ascending: false)
          .limit(1);
    }

    if (response.isEmpty) {
      return null;
    }

    return Map<String, dynamic>.from(response.first);
  }

  static Future<List<Map<String, dynamic>>> getTelemetryHistory(
    String dogId, {
    int limit = 80,
  }) async {
    List<dynamic> response;

    try {
      response = await supabase
          .from('dog_telemetry')
          .select()
          .eq('dog_id', dogId)
          .order('created_at', ascending: false)
          .limit(limit);
    } catch (_) {
      response = await supabase
          .from('dog_telemetry')
          .select()
          .eq('dog_id', dogId)
          .order('event_timestamp', ascending: false)
          .limit(limit);
    }

    final rows = List<Map<String, dynamic>>.from(response);
    return rows.reversed.toList();
  }
}