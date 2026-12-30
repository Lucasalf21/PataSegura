import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment.dart';

class AppointmentDetailsScreen extends ConsumerWidget {
  final int appointmentId;

  const AppointmentDetailsScreen({super.key, required this.appointmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointmentRepo = ref.watch(appointmentRepositoryProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F4F1),
        foregroundColor: const Color(0xFF2C3E50),
        title: const Text('Appointment Details', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: FutureBuilder<Appointment?>(
        future: appointmentRepo.getAppointmentById(appointmentId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text('Appointment not found'),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          final appointment = snapshot.data!;
          final petRepo = ref.watch(petRepositoryProvider);

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with pet name and status
                  FutureBuilder(
                    future: petRepo.getPetById(appointment.petId),
                    builder: (context, petSnapshot) {
                      final petName = petSnapshot.data?.name ?? 'Unknown Pet';
                      final petImageUrl = petSnapshot.data?.profileImageUrl;

                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: const Color(0xFFF6F4F1),
                                  backgroundImage: petImageUrl != null
                                      ? NetworkImage(petImageUrl)
                                      : null,
                                  child: petImageUrl == null
                                      ? const Icon(Icons.pets, color: Color(0xFF2E7D32))
                                      : null,
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      petName,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2C3E50),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _getStatusLabel(appointment.status),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: _getStatusColor(appointment.status),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _getStatusBgColor(appointment.status).withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getStatusIcon(appointment.status),
                                color: _getStatusColor(appointment.status),
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Appointment time range
                  _buildDetailSection(
                    icon: Icons.access_time,
                    title: 'Appointment Time',
                    content:
                        '${_formatTime(appointment.appointmentDate)} - ${_formatTime(appointment.appointmentEndTime)} (30 min)',
                  ),
                  const SizedBox(height: 16),

                  // Appointment notes
                  if (appointment.notes != null &&
                      appointment.notes!.isNotEmpty) ...[
                    _buildDetailSection(
                      icon: Icons.notes,
                      title: 'Appointment Notes',
                      content: appointment.notes!,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (appointment.urgency != null &&
                      appointment.urgency!.isNotEmpty) ...[
                    _buildDetailSection(
                      icon: Icons.priority_high,
                      title: 'Agent Urgency',
                      content: appointment.urgency!,
                      isHighlight: true,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (appointment.preAppointmentReport != null &&
                      appointment.preAppointmentReport!.isNotEmpty) ...[
                    _buildDetailSection(
                      icon: Icons.description_outlined,
                      title: 'Pre-Appointment Report',
                      content: appointment.preAppointmentReport!,
                      isHighlight: true,
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Vet notes
                  if (appointment.vetNotes != null &&
                      appointment.vetNotes!.isNotEmpty) ...[
                    _buildDetailSection(
                      icon: Icons.medical_services,
                      title: 'Vet Notes',
                      content: appointment.vetNotes!,
                      isHighlight: true,
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Created and updated dates
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailSection(
                          icon: Icons.access_time,
                          title: 'Created',
                          content: _formatDateTime(appointment.createdAt),
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDetailSection(
                          icon: Icons.update,
                          title: 'Updated',
                          content: _formatDateTime(appointment.updatedAt),
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailSection({
    required IconData icon,
    required String title,
    required String content,
    bool isHighlight = false,
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: BoxDecoration(
        color: isHighlight ? Colors.blue.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlight ? Colors.blue.shade200 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: compact ? 16 : 20,
                color: isHighlight ? Colors.blue.shade700 : const Color(0xFF2E7D32),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: compact ? 13 : 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2C3E50),
                ),
              ),
            ],
          ),
          if (!compact) const SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              fontSize: compact ? 12 : 15,
              color: isHighlight ? Colors.blue.shade900 : Colors.grey.shade800,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return const Color(0xFF2E7D32);
      case 'cancelled':
        return Colors.red.shade700;
      case 'scheduled':
        return Colors.orange.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case 'completed':
        return const Color(0xFF2E7D32);
      case 'cancelled':
        return Colors.red;
      case 'scheduled':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle_outline;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'scheduled':
        return Icons.schedule;
      default:
        return Icons.info_outline;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'scheduled':
        return 'Scheduled';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }
}
