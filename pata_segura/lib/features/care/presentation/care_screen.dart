import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pata_segura/core/router/routes.dart';
import 'package:pata_segura/features/appointments/presentation/widgets/appointment_agent_card.dart';
import 'package:pata_segura/features/auth/presentation/controller/auth_notifier.dart';
import 'package:pata_segura/features/care/presentation/widgets/full_analysis_card.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/core/widgets/custom_dialog.dart';

class CareScreen extends ConsumerWidget {
  const CareScreen({super.key});

  void _showPreAppointmentReport(BuildContext context, String report) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 16, 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Notes for your vet',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close, color: Colors.black54),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.grey.shade100,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          report,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2C3E50),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: report));
                            if (!sheetContext.mounted) return;
                            ScaffoldMessenger.of(sheetContext).showSnackBar(
                              const SnackBar(
                                content: Text('Vet notes copied successfully!'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 20),
                          label: const Text(
                            'Copy Notes for Vet',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(petDashboardProvider);
    final appointmentBar = dashboardAsync.maybeWhen<Widget?>(
      data: (status) {
        if (status.pets.isEmpty) return null;

        final recommendation = status.appointmentRecommendation;
        if (status.isLoadingAppointmentAgent) {
          return const _FloatingAppointmentPanel(
            child: Card(
              elevation: 0,
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Preparing Vet Copilot notes...',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (recommendation == null) return null;

        return _FloatingAppointmentPanel(
          child: AppointmentAgentCard(
            recommendation: recommendation,
            onBookAppointment: () {
              final suggestedSlot = recommendation.suggestedSlot;
              final pet = status.selectedPet;
              if (suggestedSlot == null || pet == null) return;

              context.push(
                AppRoutes.bookAppointment,
                extra: {
                  'petId': pet.id,
                  'dateTime': suggestedSlot,
                  'notes':
                      'Vet Copilot recommendation: ${recommendation.reason}',
                  'preAppointmentReport': recommendation.preAppointmentReport,
                  'urgency': recommendation.urgency,
                  'agentSummary': recommendation.agentSummary,
                },
              );
            },
            onViewReport: () => _showPreAppointmentReport(
              context,
              recommendation.preAppointmentReport,
            ),
          ),
        );
      },
      orElse: () => null,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      bottomNavigationBar: appointmentBar,
      body: dashboardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Error: $err',
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(petDashboardProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (status) {
          if (status.pets.isEmpty) {
            return const Center(child: Text('No pets registered yet.'));
          }

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                pinned: true,
                backgroundColor: const Color(0xFFF6F4F1),
                title: status.pets.length > 1
                    ? DropdownButton<String>(
                        value: status.selectedPet?.id.toString(),
                        onChanged: (petId) {
                          if (petId != null) {
                            final pet = status.pets.firstWhere(
                              (p) => p.id.toString() == petId,
                            );
                            ref
                                .read(petDashboardProvider.notifier)
                                .selectPet(pet);
                          }
                        },
                        selectedItemBuilder: (BuildContext context) {
                          return status.pets
                              .map(
                                (pet) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('${pet.name} Care'),
                                ),
                              )
                              .toList();
                        },
                        items: status.pets
                            .map(
                              (pet) => DropdownMenuItem<String>(
                                value: pet.id.toString(),
                                child: Text(pet.name),
                              ),
                            )
                            .toList(),
                      )
                    : Text('${status.selectedPet?.name ?? 'Pet'} Care'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: () async {
                      final confirmed = await showAppDialog(
                        context: context,
                        title: 'Log out',
                        content: 'Are you sure you want to log out?',
                        confirmText: 'Log out',
                        isDestructive: true,
                      );
                      if (confirmed == true) {
                        ref.read(authProvider.notifier).logout();
                      }
                    },
                  ),
                ],
              ),
              if (status.aiAnalysis != null || status.isLoadingAi)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: FullAnalysisCard(
                      analysis: status.aiAnalysis,
                      isLoading: status.isLoadingAi,
                    ),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Center(
                      child: Text(
                        'No health alerts for ${status.selectedPet?.name ?? 'your pet'} at the moment.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingAppointmentPanel extends StatelessWidget {
  final Widget child;

  const _FloatingAppointmentPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.34;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            child: Material(
              color: Colors.transparent,
              elevation: 10,
              shadowColor: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(12),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
