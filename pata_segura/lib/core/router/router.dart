import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:pata_segura/core/router/routes.dart';
import 'package:pata_segura/features/auth/presentation/controller/auth_notifier.dart';
import 'package:pata_segura/features/home/presentation/main_screen.dart';
import 'package:pata_segura/features/auth/presentation/login_screen.dart';
import 'package:pata_segura/features/auth/presentation/register_screen.dart';
import 'package:pata_segura/features/pets/presentation/add_pet_screen.dart';
import 'package:pata_segura/features/health/presentation/llm_test_screen.dart';
import 'package:pata_segura/features/health/presentation/metric_detail_screen.dart';
import 'package:pata_segura/features/triage/presentation/triage_screen.dart';
import 'package:pata_segura/features/appointments/presentation/screens/appointments_list_screen.dart';
import 'package:pata_segura/features/appointments/presentation/screens/book_appointment_screen.dart';
import 'package:pata_segura/features/appointments/presentation/screens/appointment_details_screen.dart';
import 'package:pata_segura/features/ux-agent/presentation/ux_agent_screen.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';

part 'router.g.dart';

@riverpod
GoRouter router(Ref ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: AppRoutes.login,
    redirect: (context, state) {
      final isLoading = authState.isLoading;
      if (isLoading) return null;

      final isLoggedIn = authState.value != null;
      final isAuthPage =
          state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.register;

      if (!isLoggedIn && !isAuthPage) return AppRoutes.login;
      if (isLoggedIn && isAuthPage) return AppRoutes.home;

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const MainScreen(),
      ),

      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),

      GoRoute(
        path: AppRoutes.addPet,
        builder: (context, state) {
          final pet = state.extra is Pet ? state.extra as Pet : null;
          return AddPetScreen(pet: pet);
        },
      ),

      GoRoute(
        path: AppRoutes.metricDetail,
        builder: (context, state) {
          final args = state.extra as MetricDetailArgs;
          return MetricDetailScreen(
            dogId: args.dogId,
            metricTitle: args.metricTitle,
            valueKeys: args.valueKeys,
            unit: args.unit,
            isNominal: args.isNominal,
          );
        },
      ),

      GoRoute(
        path: AppRoutes.llmTest,
        builder: (context, state) => const LlmTestScreen(),
      ),

      GoRoute(
        path: AppRoutes.triage,
        builder: (context, state) => const TriageScreen(),
      ),

      GoRoute(
        path: AppRoutes.appointments,
        builder: (context, state) {
          final petId = state.uri.queryParameters['petId'];
          return AppointmentsListScreen(
            petId: petId != null ? int.tryParse(petId) : null,
          );
        },
      ),

      GoRoute(
        path: AppRoutes.bookAppointment,
        builder: (context, state) {
          final id = state.uri.queryParameters['id'];
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          return BookAppointmentScreen(
            appointmentId: id != null ? int.tryParse(id) : null,
            initialPetId: extra?['petId'] as int?,
            initialDateTime: extra?['dateTime'] as DateTime?,
            initialNotes: extra?['notes'] as String?,
            preAppointmentReport: extra?['preAppointmentReport'] as String?,
            urgency: extra?['urgency'] as String?,
            agentSummary: extra?['agentSummary'] == null
                ? null
                : Map<String, dynamic>.from(extra?['agentSummary'] as Map),
          );
        },
      ),

      GoRoute(
        path: AppRoutes.appointmentDetails,
        builder: (context, state) {
          final id = state.uri.queryParameters['id'];
          return AppointmentDetailsScreen(
            appointmentId: id != null ? int.tryParse(id) ?? 0 : 0,
          );
        },
      ),

      GoRoute(
        path: AppRoutes.underwriting,
        builder: (context, state) => const UXAgentScreen(),
      ),
    ],
  );
}
