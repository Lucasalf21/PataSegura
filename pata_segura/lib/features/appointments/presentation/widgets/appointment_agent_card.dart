import 'package:flutter/material.dart';
import 'package:pata_segura/features/appointments/domain/entities/appointment_recommendation.dart';

class AppointmentAgentCard extends StatelessWidget {
  final AppointmentRecommendation recommendation;
  final VoidCallback onBookAppointment;
  final VoidCallback onViewReport;

  const AppointmentAgentCard({
    super.key,
    required this.recommendation,
    required this.onBookAppointment,
    required this.onViewReport,
  });

  @override
  Widget build(BuildContext context) {
    final urgencyColor = _urgencyColor(recommendation.urgency);
    final suggestedSlot = recommendation.suggestedSlot;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: urgencyColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.event_available_outlined,
                    color: urgencyColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: const Text(
                    'Vet appointment recommended',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: urgencyColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.priority_high, size: 18, color: urgencyColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      suggestedSlot == null
                          ? 'No open times found in the recommended window. You can still contact the clinic directly.'
                          : 'A visit is recommended. We can prefill ${_formatSlot(suggestedSlot)}, and you can change it before confirming.',
                      style: TextStyle(
                        color: urgencyColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: urgencyColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    onPressed: suggestedSlot == null ? null : onBookAppointment,
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: const FittedBox(
                      child: Text('Book visit', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: urgencyColor.withValues(alpha: 0.1),
                      foregroundColor: urgencyColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    onPressed: onViewReport,
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const FittedBox(
                      child: Text('Vet notes', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _urgencyColor(String urgency) {
    switch (urgency) {
      case 'high':
        return Colors.red.shade700;
      case 'medium':
        return Colors.orange.shade800;
      default:
        return Colors.green.shade700;
    }
  }

  String _formatSlot(DateTime slot) {
    final minute = slot.minute.toString().padLeft(2, '0');
    return '${slot.day}/${slot.month}/${slot.year} at ${slot.hour}:$minute';
  }
}
