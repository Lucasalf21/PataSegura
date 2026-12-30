import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pata_segura/features/claims/domain/entities/claim_extraction.dart';
import 'package:pata_segura/features/claims/domain/entities/claim.dart';
import 'package:pata_segura/features/claims/presentation/controller/claims_notifier.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/features/profile/presentation/controller/profile_notifier.dart';
import 'package:pata_segura/features/profile/presentation/plan_screen.dart';
import 'package:pata_segura/core/widgets/custom_dialog.dart';

class ClaimsScreen extends ConsumerStatefulWidget {
  const ClaimsScreen({super.key});

  @override
  ConsumerState<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends ConsumerState<ClaimsScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickInvoice(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    await ref
      .read(claimsProvider.notifier)
        .submitInvoiceImage(bytes, fileName: file.name);
  }

  Future<void> _showPickerSheet() async {
    final currentPlan = ref.read(currentPlanProvider).value;
    if (currentPlan == SubscriptionPlan.basic) {
      final confirm = await showAppDialog(
        context: context,
        title: 'Premium Feature',
        content: 'You need to have a Plus or Premium plan to use the Claims Companion feature.',
        cancelText: 'Fill Manually',
        confirmText: 'Subscription Plan',
      );
      if (confirm == true && context.mounted) {
        PlanScreen.show(context);
      } else if (confirm == false && context.mounted) {
        final pet = ref.read(petDashboardProvider).value?.selectedPet;
        _showManualEntrySheet(pet);
      }
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Take photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickInvoice(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickInvoice(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showManualEntrySheet(Pet? selectedPet) {
    if (selectedPet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a pet first.')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManualClaimEntryScreen(pet: selectedPet),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petDashboardAsync = ref.watch(petDashboardProvider);
    final selectedPet = petDashboardAsync.value?.selectedPet;
    final claimsAsync = ref.watch(claimsProvider);
    final claimsState = claimsAsync.value ?? ClaimsChatState.initial();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F4F1),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF6F4F1),
          foregroundColor: const Color(0xFF2C3E50),
          title: const Text('Claims Companion', style: TextStyle(fontWeight: FontWeight.bold)),
          elevation: 0,
          centerTitle: true,
          bottom: const TabBar(
            labelColor: Color(0xFF2E7D32),
            unselectedLabelColor: Colors.black54,
            indicatorColor: Color(0xFF2E7D32),
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Companion'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildCompanionTab(claimsState, selectedPet),
            _buildHistoryTab(selectedPet),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanionTab(ClaimsChatState claimsState, Pet? selectedPet) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: claimsState.messages.length,
            itemBuilder: (context, index) {
              final message = claimsState.messages[index];
              return _MessageBubble(message: message);
            },
          ),
        ),
        if (claimsState.isProcessing || claimsState.isUploading)
          const LinearProgressIndicator(minHeight: 2),
        if (claimsState.extraction != null && claimsState.awaitingConfirmation)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _ExtractionCard(
              extraction: claimsState.extraction!,
              canSubmit: claimsState.canSubmit,
              validationMessage: claimsState.validationMessage,
              petName: selectedPet?.name,
              onConfirm: selectedPet == null ||
                      claimsState.isProcessing ||
                      claimsState.isUploading ||
                      !claimsState.canSubmit
                  ? null
                  : () {
                      ref
                          .read(claimsProvider.notifier)
                          .confirmAndSubmitClaim(petId: selectedPet.id);
                    },
            ),
          ),
        if (claimsState.pdfUrl != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(
                      claimsState.pdfUrl!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: claimsState.pdfUrl!),
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('PDF link copied'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        if (claimsState.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              claimsState.error!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                    onPressed: (claimsState.isProcessing || claimsState.isUploading)
                        ? null
                        : _showPickerSheet,
                    icon: const Icon(Icons.upload_file_rounded),
                    label: const Text(
                      'Upload invoice photo',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2C3E50),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF2C3E50), width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: (claimsState.isProcessing || claimsState.isUploading)
                        ? null
                        : () => _showManualEntrySheet(selectedPet),
                    icon: const Icon(Icons.edit_document),
                    label: const Text(
                      'Fill Manually',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(Pet? selectedPet) {
    if (selectedPet == null) {
      return const Center(child: Text('Select a pet in Care to view claims.'));
    }

    final historyAsync = ref.watch(claimsHistoryProvider(selectedPet.id));

    return historyAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Text(
          'Failed to load claims: $err',
          style: const TextStyle(color: Colors.red),
        ),
      ),
      data: (claims) {
        if (claims.isEmpty) {
          return const Center(child: Text('No claims submitted yet.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: claims.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final claim = claims[index];
            return _ClaimHistoryCard(
              claim: claim,
              onTap: () => _showClaimActions(claim),
            );
          },
        );
      },
    );
  }

  void _showClaimActions(Claim claim) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        final pdfUrl = claim.pdfUrl;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text(claim.diagnosis),
                subtitle: Text('EUR ${claim.amount.toStringAsFixed(2)}'),
              ),
              if (pdfUrl != null)
                ListTile(
                  leading: const Icon(Icons.open_in_new),
                  title: const Text('Open PDF'),
                  onTap: () async {
                    Navigator.pop(context);
                    final uri = Uri.parse(pdfUrl);
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                ),
              if (pdfUrl != null)
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: const Text('Copy PDF link'),
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: pdfUrl));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('PDF link copied')),
                      );
                    }
                    Navigator.pop(context);
                  },
                ),
              if (pdfUrl == null)
                const ListTile(
                  leading: Icon(Icons.schedule),
                  title: Text('PDF not available yet'),
                  subtitle: Text('This claim is still syncing.'),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Delete claim',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final confirmed = await showAppDialog(
                    context: context,
                    title: 'Delete claim',
                    content: 'Are you sure you want to delete this claim? This cannot be undone.',
                    confirmText: 'Delete',
                    isDestructive: true,
                  );
                  if (confirmed == true && mounted) {
                    await ref
                        .read(claimsHistoryProvider(claim.petId).notifier)
                        .deleteClaim(claim);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ClaimsMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ClaimsMessageRole.user;
    final alignment = isUser ? Alignment.centerRight : Alignment.centerLeft;
    final color = isUser ? const Color(0xFF2E7D32) : Colors.white;
    final textColor = isUser ? Colors.white : Colors.black87;
    final borderColor = isUser ? Colors.transparent : Colors.grey.shade300;

    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: Border.all(color: borderColor),
          boxShadow: [
            if (!isUser)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Text(
          message.text,
          style: TextStyle(color: textColor, fontSize: 15, height: 1.4),
        ),
      ),
    );
  }
}

class _ExtractionCard extends StatelessWidget {
  final ClaimExtraction extraction;
  final bool canSubmit;
  final String? validationMessage;
  final String? petName;
  final VoidCallback? onConfirm;

  const _ExtractionCard({
    required this.extraction,
    required this.canSubmit,
    required this.validationMessage,
    required this.petName,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.document_scanner, color: Color(0xFF2C3E50)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Confirm extracted data',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          _buildRow('Pet', petName ?? 'Select a pet in Care'),
          const SizedBox(height: 8),
          _buildRow('Clinic NIF', extraction.clinicNif),
          const SizedBox(height: 8),
          _buildRow('Amount', 'EUR ${extraction.totalAmount.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _buildRow('Diagnosis', extraction.description),
          const SizedBox(height: 20),
          if (canSubmit)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: onConfirm,
                child: const Text('Confirm and submit', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      validationMessage ??
                          'This invoice could not be validated. Please upload a clearer photo.',
                      style: TextStyle(color: Colors.orange.shade900, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class _ClaimHistoryCard extends StatelessWidget {
  final Claim claim;
  final VoidCallback onTap;

  const _ClaimHistoryCard({required this.claim, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.receipt_long, color: Colors.orange.shade700, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.diagnosis,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EUR ${claim.amount.toStringAsFixed(2)}',
                      style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Pending',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ManualClaimEntryScreen extends ConsumerStatefulWidget {
  final Pet pet;

  const ManualClaimEntryScreen({super.key, required this.pet});

  @override
  ConsumerState<ManualClaimEntryScreen> createState() =>
      _ManualClaimEntryScreenState();
}

class _ManualClaimEntryScreenState
    extends ConsumerState<ManualClaimEntryScreen> {
  final _nifController = TextEditingController();
  final _amountController = TextEditingController();
  final List<TextEditingController> _diagnosisControllers = [
    TextEditingController()
  ];

  String? _nifError;
  String? _amountError;
  String? _diagnosisError;

  @override
  void dispose() {
    _nifController.dispose();
    _amountController.dispose();
    for (final c in _diagnosisControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final nif = _nifController.text.trim();
    final amount = double.tryParse(
            _amountController.text.trim().replaceAll(',', '.')) ??
        0.0;
    final diagnosis = _diagnosisControllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .join(', ');

    bool hasError = false;
    setState(() {
      if (nif.isEmpty) {
        _nifError = 'Required field';
        hasError = true;
      } else if (nif.length != 9 || int.tryParse(nif) == null) {
        _nifError = 'NIF must be exactly 9 digits';
        hasError = true;
      } else {
        _nifError = null;
      }

      if (_amountController.text.trim().isEmpty || amount <= 0) {
        _amountError = 'Required field (must be > 0)';
        hasError = true;
      } else {
        _amountError = null;
      }

      if (diagnosis.isEmpty) {
        _diagnosisError = 'Please add at least one diagnosis item.';
        hasError = true;
      } else {
        _diagnosisError = null;
      }
    });

    if (hasError) return;

    ref.read(claimsProvider.notifier).submitManualClaim(
          petId: widget.pet.id,
          clinicNif: nif,
          diagnosis: diagnosis,
          amount: amount,
        );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F4F1),
        foregroundColor: const Color(0xFF2C3E50),
        title: const Text('Manual Claim Entry', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Clinic Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C3E50),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nifController,
              decoration: _inputDecoration('Clinic NIF', _nifError),
              keyboardType: TextInputType.number,
              maxLength: 9,
            ),
            const SizedBox(height: 24),
            Text(
              'Invoice Amount',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C3E50),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              decoration: _inputDecoration('Total Amount (EUR)', _amountError),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 24),
            Text(
              'Diagnosis / Description',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C3E50),
              ),
            ),
            if (_diagnosisError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  _diagnosisError!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                ),
              )
            else
              const SizedBox(height: 12),
            ..._diagnosisControllers.asMap().entries.map((entry) {
              final idx = entry.key;
              final controller = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        decoration: _inputDecoration('Item ${idx + 1}', null),
                      ),
                    ),
                    if (_diagnosisControllers.length > 1) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        color: Colors.red.shade400,
                        onPressed: () {
                          setState(() {
                            _diagnosisControllers.removeAt(idx);
                            controller.dispose();
                          });
                        },
                      ),
                    ]
                  ],
                ),
              );
            }),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  if (_diagnosisControllers.last.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Fill in the current item before adding another.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    return;
                  }
                  setState(() {
                    _diagnosisControllers.add(TextEditingController());
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF2E7D32),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Add Another Item', style: TextStyle(fontWeight: FontWeight.bold)),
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
                onPressed: _submit,
                child: const Text('Submit Manual Claim', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, String? errorText) {
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      labelStyle: TextStyle(color: Colors.grey.shade600),
      floatingLabelStyle: const TextStyle(color: Color(0xFF2E7D32)),
    );
  }
}
