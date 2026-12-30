import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/appointments/presentation/controller/appointments_notifier.dart';
import 'package:pata_segura/core/widgets/modern_pickers.dart';

class BookAppointmentScreen extends ConsumerStatefulWidget {
  final int? appointmentId;
  final int? initialPetId;
  final DateTime? initialDateTime;
  final String? initialNotes;
  final String? preAppointmentReport;
  final String? urgency;
  final Map<String, dynamic>? agentSummary;

  const BookAppointmentScreen({
    super.key,
    this.appointmentId,
    this.initialPetId,
    this.initialDateTime,
    this.initialNotes,
    this.preAppointmentReport,
    this.urgency,
    this.agentSummary,
  });

  @override
  ConsumerState<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen> {
  late TextEditingController _notesController;
  int? _selectedPetId;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.initialNotes);
    _selectedPetId = widget.initialPetId;
    final initialDateTime = widget.initialDateTime;
    if (initialDateTime != null && !_isBeforeCurrentMinute(initialDateTime)) {
      _selectedDate = DateTime(
        initialDateTime.year,
        initialDateTime.month,
        initialDateTime.day,
      );
      _selectedTime = TimeOfDay.fromDateTime(initialDateTime);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  bool _isBeforeCurrentMinute(DateTime date) {
    final now = DateTime.now();
    final currentMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    return date.isBefore(currentMinute);
  }

  bool get _isVetCopilotBooking =>
      widget.initialPetId != null && widget.preAppointmentReport != null;

  void _showBookingSnackBar({
    required String message,
    required IconData icon,
    required Color backgroundColor,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          content: Row(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
  }

  String _formatErrorMessage(Object error) {
    final message = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Error: ', '')
        .trim();

    if (message.isEmpty) {
      return 'Something went wrong. Please try again.';
    }

    return message;
  }

  @override
  Widget build(BuildContext context) {
    final petRepo = ref.watch(petRepositoryProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F4F1),
        foregroundColor: const Color(0xFF2C3E50),
        title: Text(
          widget.appointmentId != null
              ? 'Edit Appointment'
              : 'Book Appointment',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Your Pet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF2C3E50)),
            ),
            const SizedBox(height: 8),
            FutureBuilder(
              future: petRepo.getPets(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final pets = snapshot.data ?? [];
                if (pets.isEmpty) {
                  return const Text('No pets found. Please add a pet first.');
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          value: _selectedPetId,
                          hint: const Text('Choose a pet'),
                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                          items: pets
                              .map(
                                (pet) => DropdownMenuItem(
                                  value: pet.id,
                                  child: Text(pet.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                ),
                              )
                              .toList(),
                          onChanged: (_isVetCopilotBooking || widget.appointmentId != null)
                              ? null
                              : (value) {
                                  setState(() => _selectedPetId = value);
                                },
                        ),
                      ),
                    ),
                    if (_isVetCopilotBooking || widget.appointmentId != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.info_outline, size: 14, color: Colors.blue.shade700),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _isVetCopilotBooking
                                  ? 'This visit is linked to the pet flagged by Vet Copilot.'
                                  : 'To change the pet, please cancel this appointment and book a new one.',
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Date',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF2C3E50)),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final now = DateTime.now();
                          final firstDate = DateTime(now.year, now.month, now.day);
                          final initialDate =
                              _selectedDate != null && !_selectedDate!.isBefore(firstDate)
                              ? _selectedDate!
                              : firstDate;
                          final date = await showModernDatePicker(
                            context: context,
                            initialDate: initialDate,
                            firstDate: firstDate,
                            lastDate: firstDate.add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() => _selectedDate = date);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 20, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _selectedDate != null
                                      ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                                      : 'Select Date',
                                  style: TextStyle(
                                    color: _selectedDate != null ? Colors.black87 : Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Time',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF2C3E50)),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final time = await showModernTimePicker(
                            context: context,
                            initialTime: _selectedTime ?? TimeOfDay.now(),
                          );
                          if (time != null) {
                            final selectedDate = _selectedDate;
                            if (selectedDate != null) {
                              final selectedDateTime = DateTime(
                                selectedDate.year,
                                selectedDate.month,
                                selectedDate.day,
                                time.hour,
                                time.minute,
                              );

                              if (_isBeforeCurrentMinute(selectedDateTime)) {
                                _showBookingSnackBar(
                                  message:
                                      'Appointments must be scheduled from the current time onwards.',
                                  icon: Icons.info_outline,
                                  backgroundColor: Colors.orange.shade700,
                                );
                                return;
                              }
                            }

                            setState(() => _selectedTime = time);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time_rounded, size: 20, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _selectedTime != null
                                      ? '${_selectedTime!.hour}:${_selectedTime!.minute.toString().padLeft(2, '0')}'
                                      : 'Select Time',
                                  style: TextStyle(
                                    color: _selectedTime != null ? Colors.black87 : Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Notes (Optional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF2C3E50)),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _notesController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: "Add any notes about your pet's health or concerns...",
                  hintStyle: TextStyle(color: Colors.black38),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                onPressed: _isLoading
                    ? null
                    : () async {
                        if (_selectedPetId == null ||
                            _selectedDate == null ||
                            _selectedTime == null) {
                          _showBookingSnackBar(
                            message:
                                'Choose a pet, date, and time before booking.',
                            icon: Icons.info_outline,
                            backgroundColor: Colors.orange.shade700,
                          );
                          return;
                        }

                        final appointmentDateTime = DateTime(
                          _selectedDate!.year,
                          _selectedDate!.month,
                          _selectedDate!.day,
                          _selectedTime!.hour,
                          _selectedTime!.minute,
                        );

                        if (_isBeforeCurrentMinute(appointmentDateTime)) {
                          _showBookingSnackBar(
                            message:
                                'Appointments must be scheduled from the current time onwards.',
                            icon: Icons.info_outline,
                            backgroundColor: Colors.orange.shade700,
                          );
                          return;
                        }

                        setState(() => _isLoading = true);

                        final notifier = ref.read(
                          appointmentsProvider.notifier,
                        );

                        try {
                          if (widget.appointmentId != null) {
                            await notifier.updateAppointment(
                              appointmentId: widget.appointmentId!,
                              appointmentDate: appointmentDateTime,
                              notes: _notesController.text.isEmpty
                                  ? null
                                  : _notesController.text,
                            );
                          } else {
                            await notifier.bookAppointment(
                              petId: _selectedPetId!,
                              appointmentDate: appointmentDateTime,
                              notes: _notesController.text.isEmpty
                                  ? null
                                  : _notesController.text,
                              preAppointmentReport: widget.preAppointmentReport,
                              urgency: widget.urgency,
                              agentSummary: widget.agentSummary,
                            );
                          }

                          if (context.mounted) {
                            _showBookingSnackBar(
                              message: widget.appointmentId != null
                                  ? 'Appointment updated successfully.'
                                  : 'Appointment booked successfully.',
                              icon: Icons.check_circle_outline,
                              backgroundColor: Colors.green.shade700,
                            );
                            context.pop();
                          }
                        } catch (e) {
                          if (context.mounted) {
                            _showBookingSnackBar(
                              message: _formatErrorMessage(e),
                              icon: Icons.error_outline,
                              backgroundColor: Colors.red.shade700,
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isLoading = false);
                          }
                        }
                      },
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        widget.appointmentId != null
                            ? 'Update Appointment'
                            : 'Book Appointment',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
