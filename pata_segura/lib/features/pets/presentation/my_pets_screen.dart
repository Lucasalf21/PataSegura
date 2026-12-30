import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pata_segura/core/router/routes.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/features/auth/presentation/controller/auth_notifier.dart';
import 'package:pata_segura/features/pets/presentation/widgets/metric_card.dart';
import 'package:pata_segura/features/pets/presentation/widgets/ai_insight_card.dart';
import 'package:pata_segura/features/health/presentation/metric_detail_screen.dart';
import 'package:pata_segura/core/widgets/custom_dialog.dart';

class MyPetsScreen extends ConsumerWidget {
  const MyPetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(petDashboardProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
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
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D32).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.pets,
                        size: 64,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'No pets registered yet',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add your first pet to start tracking their health and activities.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          final newPetId = await context.push<int>(AppRoutes.addPet);
                          if (!context.mounted) return;
                          if (newPetId != null) {
                            ref.read(petDashboardProvider.notifier).preselectPetId(newPetId);
                          }
                          ref.invalidate(petDashboardProvider);
                          await ref.read(petDashboardProvider.future);
                        },
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text(
                          'Add your first pet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          Future<void> openMetricDetail({
            required String title,
            required List<String> keys,
            required String unit,
            required bool isNominal,
          }) async {
            final dogId = status.selectedPet?.telemetryDogId;
            if (dogId == null || dogId.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('This pet does not have a device ID.'),
                ),
              );
              return;
            }

            await context.push(
              AppRoutes.metricDetail,
              extra: MetricDetailArgs(
                dogId: dogId,
                metricTitle: title,
                valueKeys: keys,
                unit: unit,
                isNominal: isNominal,
              ),
            );
          }

          Future<void> editPet() async {
            final pet = status.selectedPet;
            if (pet == null) return;

            final result = await context.push<int>(AppRoutes.addPet, extra: pet);
            if (!context.mounted) return;
            if (result != null) {
              ref.invalidate(petDashboardProvider);
              await ref.read(petDashboardProvider.future);
            }
          }

          void showCollarStatusSheet() {
            showModalBottomSheet(
              context: context,
              useSafeArea: true,
              isScrollControlled: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              builder: (_) => Consumer(
                builder: (_, consumerRef, __) {
                  final sheetPets = consumerRef.watch(petDashboardProvider).maybeWhen(
                    data: (s) => s.pets,
                    orElse: () => status.pets,
                  );
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Collar Connections',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          ...sheetPets.map((pet) {
                            final isConnected = pet.telemetryDogId?.isNotEmpty ?? false;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pop(context);
                                      ref.read(petDashboardProvider.notifier).selectPet(pet);
                                    },
                                    child: CircleAvatar(
                                      radius: 20,
                                      backgroundColor: Colors.grey.shade200,
                                      backgroundImage: pet.profileImageUrl != null
                                          ? NetworkImage(pet.profileImageUrl!)
                                          : null,
                                      child: pet.profileImageUrl == null
                                          ? Icon(Icons.pets, size: 16, color: Colors.grey.shade500)
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        Navigator.pop(context);
                                        ref.read(petDashboardProvider.notifier).selectPet(pet);
                                      },
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(pet.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                          Text(
                                            isConnected ? pet.telemetryDogId! : 'No collar',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isConnected ? Colors.black54 : Colors.red.shade300,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 72,
                                    child: OutlinedButton(
                                      onPressed: isConnected
                                          ? () async {
                                              await ref.read(petRepositoryProvider).savePet(
                                                {'telemetry_dog_id': null},
                                                id: pet.id,
                                              );
                                              ref.invalidate(petDashboardProvider);
                                            }
                                          : () async {
                                              Navigator.pop(context);
                                              await context.push<int>(AppRoutes.addPet, extra: pet);
                                              if (!context.mounted) return;
                                              ref.invalidate(petDashboardProvider);
                                            },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.black87,
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        side: const BorderSide(color: Colors.black38),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                      ),
                                      child: Text(isConnected ? 'Remove' : 'Add', style: const TextStyle(fontSize: 13)),
                                    ),
                                  ),
                              const SizedBox(width: 4),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isConnected ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          }

          Future<void> deletePet() async {
            final pet = status.selectedPet;
            if (pet == null) return;

            final confirm = await showAppDialog(
              context: context,
              title: 'Delete Pet',
              content: 'Are you sure you want to delete this pet?',
              confirmText: 'Delete',
              isDestructive: true,
            );

            if (confirm != true) return;

            final repo = ref.read(petRepositoryProvider);
            await repo.deletePet(pet.id);
            ref.invalidate(petDashboardProvider);
            await ref.read(petDashboardProvider.future);
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(petDashboardProvider.future),
            child: CustomScrollView(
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
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: Colors.grey.shade200,
                                          backgroundImage: pet.profileImageUrl != null
                                              ? NetworkImage(pet.profileImageUrl!)
                                              : null,
                                          child: pet.profileImageUrl == null
                                              ? Icon(Icons.pets, size: 14, color: Colors.grey.shade500)
                                              : null,
                                        ),
                                        const SizedBox(width: 8),
                                        Text('Hello, ${pet.name}!'),
                                      ],
                                    ),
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
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage: status.selectedPet?.profileImageUrl != null
                                  ? NetworkImage(status.selectedPet!.profileImageUrl!)
                                  : null,
                              child: status.selectedPet?.profileImageUrl == null
                                  ? Icon(Icons.pets, size: 14, color: Colors.grey.shade500)
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text('Hello, ${status.selectedPet?.name ?? 'User'}!'),
                          ],
                        ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.calendar_month_outlined),
                      onPressed: () => context.push(AppRoutes.appointments),
                      tooltip: 'Appointments',
                    ),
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

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: showCollarStatusSheet,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (status.selectedPet?.telemetryDogId?.isNotEmpty ?? false)
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                (status.selectedPet?.telemetryDogId?.isNotEmpty ?? false)
                                    ? 'Collar connected · ${status.selectedPet!.telemetryDogId}'
                                    : 'No collar connected',
                                style: const TextStyle(fontSize: 14, color: Colors.black54),
                              ),
                              const Spacer(),
                              const Icon(Icons.chevron_right, size: 18, color: Colors.black38),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                if (status.aiAnalysis != null || status.isLoadingAi)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: AiInsightCard(
                        analysis: status.aiAnalysis,
                        isLoading: status.isLoadingAi,
                        vetVisitRecommended:
                            status.appointmentRecommendation != null,
                        onMoreInfo: () => ref
                            .read(bottomNavIndexProvider.notifier)
                            .setIndex(1),
                      ),
                    ),
                  ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.grey.shade800,
                              backgroundColor: Colors.grey.shade200,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                              elevation: 0,
                            ),
                            onPressed: editPet,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const FittedBox(child: Text('Edit')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              backgroundColor: Colors.red.shade50,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                              elevation: 0,
                            ),
                            onPressed: deletePet,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const FittedBox(child: Text('Remove')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              foregroundColor: const Color(0xFF2E7D32),
                              backgroundColor: const Color(0xFF2E7D32).withOpacity(0.1),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                              elevation: 0,
                            ),
                            onPressed: () async {
                              final newPetId = await context.push<int>(AppRoutes.addPet);
                              if (!context.mounted) return;
                              if (newPetId != null) {
                                ref.read(petDashboardProvider.notifier).preselectPetId(newPetId);
                              }
                              ref.invalidate(petDashboardProvider);
                              await ref.read(petDashboardProvider.future);
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const FittedBox(child: Text('Add')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF2E7D32),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.health_and_safety, size: 24),
                        label: const Text(
                          'Scan My Pet',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () => context.push(AppRoutes.triage),
                      ),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.0,
                        ),
                    delegate: SliverChildListDelegate([
                      MetricCard(
                        icon: Icons.favorite_outline,
                        title: 'Heart Rate',
                        value:
                            status.telemetry?['heart_rate']?.toString() ?? '--',
                        unit: 'bpm',
                        status: 'live',
                      ),

                      MetricCard(
                        icon: Icons.thermostat,
                        title: 'Temperature',
                        value:
                            status.telemetry?['temperature']?.toString() ??
                            '--',
                        unit: '°C',
                        status: 'stable',
                      ),

                      MetricCard(
                        icon: Icons.directions_run,
                        title: 'Activity',
                        value:
                            status.telemetry?['activity']?.toString() ?? '--',
                        unit: '',
                        status: 'updated',
                      ),

                      MetricCard(
                        icon: Icons.bedtime_outlined,
                        title: 'Sleep',
                        value:
                            status.telemetry?['sleep_hours']?.toString() ??
                            '--',
                        unit: 'hours',
                        status: 'stable',
                      ),

                      MetricCard(
                        icon: Icons.graphic_eq,
                        title: 'Stress',
                        value:
                            status.telemetry?['stress_level']?.toString() ??
                            'Low',
                        unit: '',
                        status: 'latest',
                      ),

                      MetricCard(
                        icon: Icons.trending_up,
                        title: 'Weight',
                        value:
                            status.telemetry?['weight']?.toString() ??
                            status.selectedPet?.weight?.toString() ??
                            '--',
                        unit: 'kg',
                        status: 'tracked',
                        iconBg: const Color(0xFFF6EAD6),
                        iconColor: const Color(0xFFCF8E27),
                      ),

                      MetricCard(
                        icon: Icons.location_on_outlined,
                        title: 'GPS',
                        value:
                            status.telemetry?['location']?.toString() ?? 'Home',
                        unit: '',
                        status: 'active',
                      ),

                      MetricCard(
                        icon: Icons.bolt,
                        title: 'CV Stress',
                        value:
                            status.telemetry?['cv_status']?.toString() ??
                            'Normal',
                        unit: '',
                        status: 'stable',
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
