import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/auth/data/repositories/remote/auth_repository_impl.dart';
import 'package:pata_segura/features/auth/domain/repositories/auth_repository.dart';
import 'package:pata_segura/features/auth/domain/usecases/login_use_case.dart';
import 'package:pata_segura/features/auth/domain/usecases/register_use_case.dart';
import 'package:pata_segura/features/auth/domain/usecases/login_with_google_use_case.dart';
import 'package:pata_segura/features/health/domain/repositories/health_repository.dart';
import 'package:pata_segura/features/health/data/repositories/health_repository_impl.dart';
import 'package:pata_segura/features/pets/data/repositories/pet_repository_impl.dart';
import 'package:pata_segura/features/pets/domain/repositories/pet_repository.dart';
import 'package:pata_segura/features/triage/data/repositories/triage_repository_impl.dart';
import 'package:pata_segura/features/triage/domain/repositories/triage_repository.dart';
import 'package:pata_segura/features/claims/data/repositories/claims_repository_impl.dart';
import 'package:pata_segura/features/claims/data/services/claims_ai_service.dart';
import 'package:pata_segura/features/claims/data/services/claims_pdf_service.dart';
import 'package:pata_segura/features/claims/domain/repositories/claims_repository.dart';
import 'package:pata_segura/features/ux-agent/data/repositories/underwriting_repository_impl.dart';
import 'package:pata_segura/features/ux-agent/domain/repositories/underwriting_repository.dart';
import 'package:pata_segura/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:pata_segura/features/profile/domain/repositories/profile_repository.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pata_segura/features/appointments/data/repositories/appointment_repository_impl.dart';
import 'package:pata_segura/features/appointments/domain/repositories/appointment_repository.dart';

part 'providers.g.dart';

@riverpod
SupabaseClient supabaseClient(Ref ref) {
  return Supabase.instance.client;
}

@riverpod
AuthRepository authRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthRepositoryImpl(client);
}

@riverpod
LoginUseCase loginUseCase(Ref ref) {
  final repository = ref.watch(authRepositoryProvider);
  return LoginUseCase(repository);
}

@riverpod
RegisterUseCase registerUseCase(Ref ref) {
  final repository = ref.watch(authRepositoryProvider);
  return RegisterUseCase(repository);
}

@riverpod
LoginWithGoogleUseCase loginWithGoogleUseCase(Ref ref) {
  final repository = ref.watch(authRepositoryProvider);
  return LoginWithGoogleUseCase(repository);
}

@riverpod
HealthRepository healthRepository(Ref ref) {
  return HealthRepositoryImpl();
}

@riverpod
PetRepository petRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return PetRepositoryImpl(client);
}

@riverpod
TriageRepository triageRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return TriageRepositoryImpl(client);
}

@riverpod
ClaimsAiService claimsAiService(Ref ref) {
  return ClaimsAiService(apiKey: dotenv.get('GEMINI_API_KEY'));
}

@riverpod
ClaimsPdfService claimsPdfService(Ref ref) {
  return ClaimsPdfService();
}

@riverpod
ClaimsRepository claimsRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  final aiService = ref.watch(claimsAiServiceProvider);
  final pdfService = ref.watch(claimsPdfServiceProvider);
  return ClaimsRepositoryImpl(client, aiService, pdfService);
}

@riverpod
ProfileRepository profileRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return ProfileRepositoryImpl(client);
}

@riverpod
UnderwritingRepository underwritingRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return UnderwritingRepositoryImpl(client);
}

@riverpod
AppointmentRepository appointmentRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return AppointmentRepositoryImpl(client);
}