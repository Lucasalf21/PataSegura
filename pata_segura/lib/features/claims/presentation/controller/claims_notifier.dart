import 'dart:async';
import 'dart:typed_data';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/claims/data/local/claims_local_store.dart';
import 'package:pata_segura/features/claims/domain/entities/claim.dart';
import 'package:pata_segura/features/claims/domain/entities/claim_extraction.dart';

part 'claims_notifier.g.dart';

enum ClaimsMessageRole { user, assistant }

class ClaimsMessage {
  final String text;
  final ClaimsMessageRole role;

  const ClaimsMessage({required this.text, required this.role});
}

class ClaimsChatState {
  final List<ClaimsMessage> messages;
  final Uint8List? invoiceImage;
  final String? invoiceFileName;
  final ClaimExtraction? extraction;
  final bool canSubmit;
  final String? validationMessage;
  final bool awaitingConfirmation;
  final bool isProcessing;
  final bool isUploading;
  final String? pdfUrl;
  final String? error;

  const ClaimsChatState({
    required this.messages,
    this.invoiceImage,
    this.invoiceFileName,
    this.extraction,
    required this.canSubmit,
    this.validationMessage,
    required this.awaitingConfirmation,
    required this.isProcessing,
    required this.isUploading,
    this.pdfUrl,
    this.error,
  });

  factory ClaimsChatState.initial() {
    return const ClaimsChatState(
      messages: [
        ClaimsMessage(
          text: 'Hi! Upload your invoice photo and I will extract the details.',
          role: ClaimsMessageRole.assistant,
        ),
      ],
      canSubmit: false,
      awaitingConfirmation: false,
      isProcessing: false,
      isUploading: false,
    );
  }

  ClaimsChatState copyWith({
    List<ClaimsMessage>? messages,
    Uint8List? invoiceImage,
    String? invoiceFileName,
    ClaimExtraction? extraction,
    bool? canSubmit,
    String? validationMessage,
    bool? awaitingConfirmation,
    bool? isProcessing,
    bool? isUploading,
    String? pdfUrl,
    String? error,
  }) {
    return ClaimsChatState(
      messages: messages ?? this.messages,
      invoiceImage: invoiceImage ?? this.invoiceImage,
      invoiceFileName: invoiceFileName ?? this.invoiceFileName,
      extraction: extraction ?? this.extraction,
      canSubmit: canSubmit ?? this.canSubmit,
      validationMessage: validationMessage ?? this.validationMessage,
      awaitingConfirmation: awaitingConfirmation ?? this.awaitingConfirmation,
      isProcessing: isProcessing ?? this.isProcessing,
      isUploading: isUploading ?? this.isUploading,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      error: error,
    );
  }
}

@riverpod
class ClaimsHistory extends _$ClaimsHistory {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  FutureOr<List<Claim>> build(int petId) async {
    final localStore = await _localStore();
    final cached = await localStore.getCachedClaims(petId);

    if (cached.isNotEmpty) {
      state = AsyncData(cached);
    }

    _startConnectivityListener(petId);
    try {
      await _syncQueuedClaims(petId: petId);
    } catch (_) {}

    final repo = ref.read(claimsRepositoryProvider);
    final remote = await repo.fetchClaimsHistory(petId);

    final userId = _userId();
    final queued = userId == null
        ? <QueuedClaim>[]
        : await localStore.getQueuedClaims(userId, petId: petId);

    final merged = [
      ...queued.map((item) => item.claim),
      ...remote,
    ];

    await localStore.cacheClaims(petId, merged);
    return merged;
  }

  Future<void> addLocalClaim(Claim claim) async {
    final localStore = await _localStore();
    await localStore.addCachedClaim(claim.petId, claim);

    final current = state.value ?? [];
    state = AsyncData([claim, ...current]);
  }

  Future<void> addQueuedClaim(Claim claim) async {
    final userId = _userId();
    if (userId == null) return;

    final localStore = await _localStore();
    await localStore.enqueueClaim(userId, claim);
    await addLocalClaim(claim);
  }

  Future<void> deleteClaim(Claim claim) async {
    final localStore = await _localStore();

    if (claim.id != null) {
      await ref.read(claimsRepositoryProvider).deleteClaim(claim.id as String);
    } else {
      final userId = _userId();
      if (userId != null) {
        await localStore.removeQueuedClaimByFields(userId, claim);
      }
    }

    await localStore.removeCachedClaim(claim.petId, claim);

    final current = state.value ?? [];
    state = AsyncData(
      current.where((c) {
        if (claim.id != null) return c.id != claim.id;
        return !(c.petId == claim.petId &&
            c.clinicNif == claim.clinicNif &&
            c.diagnosis == claim.diagnosis &&
            c.amount == claim.amount);
      }).toList(),
    );
  }

  Future<void> _syncQueuedClaims({int? petId}) async {
    final userId = _userId();
    if (userId == null) return;

    final localStore = await _localStore();
    final queued = await localStore.getQueuedClaims(userId, petId: petId);
    if (queued.isEmpty) return;

    final repo = ref.read(claimsRepositoryProvider);

    for (final item in queued) {
      try {
        final saved = await repo.saveClaim(item.claim);
        await localStore.removeQueuedClaim(userId, item.queuedAt);
        await _replaceQueuedWithSaved(saved, item.claim);
      } catch (_) {
        break;
      }
    }
  }

  Future<void> _replaceQueuedWithSaved(Claim saved, Claim queued) async {
    final current = state.value ?? [];
    final updated = <Claim>[saved];

    for (final claim in current) {
      if (_isSameClaim(claim, queued) && claim.pdfUrl == null) {
        continue;
      }
      updated.add(claim);
    }

    final localStore = await _localStore();
    await localStore.cacheClaims(saved.petId, updated);
    state = AsyncData(updated);
  }

  bool _isSameClaim(Claim a, Claim b) {
    return a.petId == b.petId &&
        a.clinicNif == b.clinicNif &&
        a.diagnosis == b.diagnosis &&
        a.amount == b.amount;
  }

  void _startConnectivityListener(int petId) {
    _connectivitySub?.cancel();
    _connectivitySub = Connectivity().onConnectivityChanged.listen((result) {
      if (!result.contains(ConnectivityResult.none)) {
        unawaited(_syncQueuedClaims(petId: petId));
      }
    });

    ref.onDispose(() {
      _connectivitySub?.cancel();
    });
  }

  String? _userId() {
    final client = ref.read(supabaseClientProvider);
    return client.auth.currentUser?.id;
  }

  Future<ClaimsLocalStore> _localStore() async {
    final prefs = await SharedPreferences.getInstance();
    return ClaimsLocalStore(prefs);
  }
}

@riverpod
class ClaimsNotifier extends _$ClaimsNotifier {
  @override
  FutureOr<ClaimsChatState> build() {
    return ClaimsChatState.initial();
  }

  Future<void> submitInvoiceImage(Uint8List bytes, {String? fileName}) async {
    final current = state.value ?? ClaimsChatState.initial();

    state = AsyncData(
      current.copyWith(
        invoiceImage: bytes,
        invoiceFileName: fileName,
        isProcessing: true,
        error: null,
        messages: [
          ...current.messages,
          ClaimsMessage(
            text: fileName == null
                ? 'Uploaded an invoice photo.'
                : 'Uploaded: $fileName',
            role: ClaimsMessageRole.user,
          ),
          const ClaimsMessage(
            text: 'Invoice received. Extracting details...',
            role: ClaimsMessageRole.assistant,
          ),
        ],
      ),
    );

    try {
      final extraction =
          await ref.read(claimsRepositoryProvider).processInvoiceWithAI(bytes);

      final validationMessage = _validateExtraction(extraction);
      final canSubmit = validationMessage == null;

      final summary =
          'I found clinic NIF ${extraction.clinicNif}, amount EUR ${extraction.totalAmount.toStringAsFixed(2)}, diagnosis "${extraction.description}". Please confirm.';

      final messages = <ClaimsMessage>[
        ...(state.value?.messages ?? []),
        ClaimsMessage(text: summary, role: ClaimsMessageRole.assistant),
      ];

      if (!canSubmit) {
        messages.add(
          ClaimsMessage(
            text: validationMessage!,
            role: ClaimsMessageRole.assistant,
          ),
        );
      }

      final updated = (state.value ?? ClaimsChatState.initial()).copyWith(
        extraction: extraction,
        awaitingConfirmation: true,
        isProcessing: false,
        canSubmit: canSubmit,
        validationMessage: validationMessage,
        messages: messages,
      );

      state = AsyncData(updated);
    } catch (e) {
      final updated = (state.value ?? ClaimsChatState.initial()).copyWith(
        isProcessing: false,
        error: e.toString(),
        messages: [
          ...(state.value?.messages ?? []),
          ClaimsMessage(
            text: 'Sorry, I could not read the invoice. Try another photo.',
            role: ClaimsMessageRole.assistant,
          ),
        ],
      );

      state = AsyncData(updated);
    }
  }

  String? _validateExtraction(ClaimExtraction extraction) {
    final nif = extraction.clinicNif.trim();
    final description = extraction.description.trim();

    if (nif.isEmpty || extraction.totalAmount <= 0 || description.isEmpty) {
      return 'Oops! This image does not look like a valid veterinary invoice. Please make sure the clinic tax ID and amounts are clearly visible and try again.';
    }

    final lowered = description.toLowerCase();
    const invalidHints = [
      'not a valid invoice',
      'not an invoice',
      'invalid invoice',
      'not a receipt',
      'invalid document',
    ];

    for (final hint in invalidHints) {
      if (lowered.contains(hint)) {
        return 'Oops! This image does not look like a valid veterinary invoice. Please make sure the clinic tax ID and amounts are clearly visible and try again.';
      }
    }

    return null;
  }

  Future<void> confirmAndSubmitClaim({required int petId}) async {
    final current = state.value ?? ClaimsChatState.initial();
    final extraction = current.extraction;

    if (extraction == null) return;

    state = AsyncData(
      current.copyWith(
        isUploading: true,
        awaitingConfirmation: false,
        error: null,
      ),
    );

    final claim = Claim(
      petId: petId,
      clinicNif: extraction.clinicNif,
      diagnosis: extraction.description,
      amount: extraction.totalAmount,
      status: 'pending',
    );

    try {

      final saved =
          await ref.read(claimsRepositoryProvider).saveClaim(claim);

      await ref
          .read(claimsHistoryProvider(petId).notifier)
          .addLocalClaim(saved);

      final updated = (state.value ?? ClaimsChatState.initial()).copyWith(
        isUploading: false,
        pdfUrl: saved.pdfUrl,
        messages: [
          ...(state.value?.messages ?? []),
          const ClaimsMessage(
            text: 'Claim submitted. Your PDF is ready to download.',
            role: ClaimsMessageRole.assistant,
          ),
        ],
      );

      state = AsyncData(updated);
    } catch (e) {
      final shouldQueue = _isNetworkError(e);
      if (shouldQueue) {
        await ref
            .read(claimsHistoryProvider(petId).notifier)
            .addQueuedClaim(claim);
      }

      final updated = (state.value ?? ClaimsChatState.initial()).copyWith(
        isUploading: false,
        error: shouldQueue ? null : e.toString(),
        messages: [
          ...(state.value?.messages ?? []),
          ClaimsMessage(
            text: shouldQueue
                ? 'You are offline. The claim was queued and will sync automatically.'
                : 'Submission failed. Please try again.',
            role: ClaimsMessageRole.assistant,
          ),
        ],
      );

      state = AsyncData(updated);
    }
  }

  Future<void> submitManualClaim({
    required int petId,
    required String clinicNif,
    required String diagnosis,
    required double amount,
  }) async {
    final current = state.value ?? ClaimsChatState.initial();

    state = AsyncData(
      current.copyWith(
        isUploading: true,
        awaitingConfirmation: false,
        error: null,
      ),
    );

    final claim = Claim(
        petId: petId,
        clinicNif: clinicNif,
        diagnosis: diagnosis,
        amount: amount,
        status: 'pending');

    try {
      final saved = await ref.read(claimsRepositoryProvider).saveClaim(claim);
      await ref.read(claimsHistoryProvider(petId).notifier).addLocalClaim(saved);

      final updated = (state.value ?? ClaimsChatState.initial()).copyWith(
        isUploading: false,
        pdfUrl: saved.pdfUrl,
        messages: [
          ...(state.value?.messages ?? []),
          const ClaimsMessage(
            text: 'Manual claim submitted. Your PDF is ready to download.',
            role: ClaimsMessageRole.assistant,
          ),
        ],
      );

      state = AsyncData(updated);
    } catch (e) {
      final shouldQueue = _isNetworkError(e);
      if (shouldQueue) {
        await ref
            .read(claimsHistoryProvider(petId).notifier)
            .addQueuedClaim(claim);
      }

      final updated = (state.value ?? ClaimsChatState.initial()).copyWith(
        isUploading: false,
        error: shouldQueue ? null : e.toString(),
        messages: [
          ...(state.value?.messages ?? []),
          ClaimsMessage(
            text: shouldQueue
                ? 'You are offline. The claim was queued and will sync automatically.'
                : 'Submission failed. Please try again.',
            role: ClaimsMessageRole.assistant,
          ),
        ],
      );

      state = AsyncData(updated);
    }
  }

  bool _isNetworkError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('network') ||
        message.contains('connection');
  }
}
