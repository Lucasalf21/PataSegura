import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/core/router/routes.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment.dart';
import 'package:pata_segura/features/appointments/presentation/controller/appointments_notifier.dart';
import 'package:pata_segura/features/appointments/presentation/widgets/appointment_card.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';
import 'package:pata_segura/core/widgets/custom_dialog.dart';

class AppointmentsListScreen extends ConsumerWidget {
  final int? petId;

  const AppointmentsListScreen({super.key, this.petId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointmentsState = ref.watch(appointmentsProvider);
    final petRepo = ref.watch(petRepositoryProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F4F1),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF6F4F1),
          foregroundColor: const Color(0xFF2C3E50),
          title: const Text('Appointments', style: TextStyle(fontWeight: FontWeight.bold)),
          elevation: 0,
          bottom: const TabBar(
            labelColor: Color(0xFF2E7D32),
            unselectedLabelColor: Colors.black54,
            indicatorColor: Color(0xFF2E7D32),
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Scheduled'),
              Tab(text: 'Cancelled'),
              Tab(text: 'Completed'),
            ],
          ),
        ),
        body: appointmentsState.when(
          data: (state) {
            final visibleAppointments = petId == null
                ? state.appointments
                : state.appointments
                      .where((appointment) => appointment.petId == petId)
                      .toList();

            if (visibleAppointments.isEmpty) {
              return _buildEmptyState(
                context,
                icon: Icons.calendar_today,
                message: 'No appointments yet',
                showBookButton: true,
              );
            }

            return FutureBuilder(
              future: petRepo.getPets(),
              builder: (context, petSnapshot) {
                if (!petSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final pets = petSnapshot.data ?? [];
                final petMap = {for (var pet in pets) pet.id: pet};

                return TabBarView(
                  children: [
                    _buildAppointmentsTab(
                      context,
                      ref,
                      appointments: _filterByStatus(
                        visibleAppointments,
                        'scheduled',
                      ),
                      petMap: petMap,
                      emptyMessage: 'No scheduled appointments',
                      showBookButton: true,
                    ),
                    _buildAppointmentsTab(
                      context,
                      ref,
                      appointments: _filterByStatus(
                        visibleAppointments,
                        'cancelled',
                      ),
                      petMap: petMap,
                      emptyMessage: 'No cancelled appointments',
                    ),
                    _buildAppointmentsTab(
                      context,
                      ref,
                      appointments: _filterByStatus(
                        visibleAppointments,
                        'completed',
                      ),
                      petMap: petMap,
                      emptyMessage: 'No completed appointments',
                    ),
                  ],
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: $error', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(appointmentsProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onPressed: () => context.push(AppRoutes.bookAppointment),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  List<Appointment> _filterByStatus(
    List<Appointment> appointments,
    String status,
  ) {
    return appointments
        .where((appointment) => appointment.status == status)
        .toList();
  }

  Widget _buildAppointmentsTab(
    BuildContext context,
    WidgetRef ref, {
    required List<Appointment> appointments,
    required Map<int, Pet> petMap,
    required String emptyMessage,
    bool showBookButton = false,
  }) {
    if (appointments.isEmpty) {
      return _buildEmptyState(
        context,
        icon: Icons.event_busy,
        message: emptyMessage,
        showBookButton: showBookButton,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 88),
      itemCount: appointments.length + (showBookButton ? 1 : 0),
      itemBuilder: (context, index) {
        if (showBookButton && index == appointments.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: SizedBox(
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
                onPressed: () => context.push(AppRoutes.bookAppointment),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text(
                  'Book New Appointment',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          );
        }

        final appointment = appointments[index];
        final pet = petMap[appointment.petId];
        final petName = pet?.name ?? 'Unknown Pet';

        return AppointmentCard(
          appointment: appointment,
          petName: petName,
          onTap: () {
            context.push(
              '${AppRoutes.appointmentDetails}?id=${appointment.id}',
            );
          },
          onEdit: appointment.status == 'scheduled'
              ? () {
                  context.push(
                    '${AppRoutes.bookAppointment}?id=${appointment.id}',
                    extra: {
                      'petId': appointment.petId,
                      'dateTime': appointment.appointmentDate,
                      'notes': appointment.notes,
                    },
                  );
                }
              : null,
          onCancel: appointment.status == 'scheduled'
              ? () {
                  _showCancelDialog(context, ref, appointment.id);
                }
              : null,
          onMarkCompleted: appointment.status == 'scheduled'
              ? () {
                  _showMarkCompletedDialog(context, ref, appointment.id);
                }
              : null,
          onDelete:
              appointment.status == 'cancelled' ||
                  appointment.status == 'completed'
              ? () {
                  _showDeleteDialog(context, ref, appointment.id);
                }
              : null,
        );
      },
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String message,
    required bool showBookButton,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: const Color(0xFF2E7D32)),
            ),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C3E50),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              showBookButton
                  ? 'Your scheduled visits will appear here.'
                  : 'No appointments match this criteria.',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            if (showBookButton) ...[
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
                  onPressed: () => context.push(AppRoutes.bookAppointment),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text(
                    'Book an appointment',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(
    BuildContext context,
    WidgetRef ref,
    int appointmentId,
  ) async {
    final confirm = await showAppDialog(
      context: context,
      title: 'Delete Appointment',
      content: 'Delete this appointment from your history? This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (confirm == true) {
      ref.read(appointmentsProvider.notifier).deleteAppointment(appointmentId);
    }
  }

  Future<void> _showCancelDialog(
    BuildContext context,
    WidgetRef ref,
    int appointmentId,
  ) async {
    final confirm = await showAppDialog(
      context: context,
      title: 'Cancel Appointment',
      content: 'Are you sure you want to cancel this appointment?',
      cancelText: 'No',
      confirmText: 'Yes',
      isDestructive: true,
    );
    if (confirm == true) {
      ref.read(appointmentsProvider.notifier).cancelAppointment(appointmentId);
    }
  }

  Future<void> _showMarkCompletedDialog(
    BuildContext context,
    WidgetRef ref,
    int appointmentId,
  ) async {
    final TextEditingController vetNotesController = TextEditingController();

    final confirm = await showAppDialog(
      context: context,
      title: 'Mark Appointment as Completed',
      contentWidget: TextField(
        controller: vetNotesController,
        decoration: const InputDecoration(
          hintText: 'Add vet notes (optional)',
          border: OutlineInputBorder(),
        ),
        maxLines: 3,
      ),
      confirmText: 'Confirm',
    );
    if (confirm == true) {
      ref.read(appointmentsProvider.notifier).markAppointmentCompleted(
        appointmentId,
        vetNotes: vetNotesController.text.isNotEmpty
            ? vetNotesController.text
            : null,
      );
    }
  }
}
