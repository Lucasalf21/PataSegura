import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pata_segura/features/claims/domain/entities/claim.dart';

class ClaimsLocalStore {
  final SharedPreferences _prefs;

  ClaimsLocalStore(this._prefs);

  String _historyKey(int petId) => 'claims_history_$petId';
  String _queueKey(String userId) => 'claims_queue_$userId';

  Future<List<Claim>> getCachedClaims(int petId) async {
    final raw = _prefs.getStringList(_historyKey(petId)) ?? [];
    return raw
        .map((item) => _claimFromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();
  }

  Future<void> cacheClaims(int petId, List<Claim> claims) async {
    final payload = claims.map((claim) => jsonEncode(_claimToJson(claim))).toList();
    await _prefs.setStringList(_historyKey(petId), payload);
  }

  Future<void> addCachedClaim(int petId, Claim claim) async {
    final current = await getCachedClaims(petId);
    current.insert(0, claim);
    await cacheClaims(petId, current);
  }

  Future<void> removeCachedClaim(int petId, Claim claim) async {
    final current = await getCachedClaims(petId);
    current.removeWhere((c) {
      if (claim.id != null) return c.id == claim.id;
      return _isSameClaim(c, claim);
    });
    await cacheClaims(petId, current);
  }

  Future<void> removeQueuedClaimByFields(String userId, Claim claim) async {
    final queued = await getQueuedClaims(userId);
    queued.removeWhere((item) => _isSameClaim(item.claim, claim));
    await _saveQueue(userId, queued);
  }

  bool _isSameClaim(Claim a, Claim b) {
    return a.petId == b.petId &&
        a.clinicNif == b.clinicNif &&
        a.diagnosis == b.diagnosis &&
        a.amount == b.amount;
  }

  Future<List<QueuedClaim>> getQueuedClaims(String userId, {int? petId}) async {
    final raw = _prefs.getStringList(_queueKey(userId)) ?? [];
    final queued = raw
        .map((item) => _queuedFromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();

    if (petId == null) return queued;
    return queued.where((item) => item.claim.petId == petId).toList();
  }

  Future<void> enqueueClaim(String userId, Claim claim) async {
    final queued = await getQueuedClaims(userId);
    queued.insert(0, QueuedClaim(claim: claim, queuedAt: DateTime.now()));
    await _saveQueue(userId, queued);
  }

  Future<void> removeQueuedClaim(String userId, DateTime queuedAt) async {
    final queued = await getQueuedClaims(userId);
    queued.removeWhere((item) => item.queuedAt.isAtSameMomentAs(queuedAt));
    await _saveQueue(userId, queued);
  }

  Future<void> _saveQueue(String userId, List<QueuedClaim> queued) async {
    final payload = queued.map((item) => jsonEncode(_queuedToJson(item))).toList();
    await _prefs.setStringList(_queueKey(userId), payload);
  }

  Claim _claimFromJson(Map<String, dynamic> json) {
    return Claim(
      id: json['id']?.toString(),
      petId: json['pet_id'] as int? ?? 0,
      clinicNif: json['clinic_nif'] ?? '',
      diagnosis: json['diagnosis'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      pdfUrl: json['pdf_url'],
      status: json['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> _claimToJson(Claim claim) {
    return {
      'id': claim.id,
      'pet_id': claim.petId,
      'clinic_nif': claim.clinicNif,
      'diagnosis': claim.diagnosis,
      'amount': claim.amount,
      'pdf_url': claim.pdfUrl,
      'status': claim.status,
    };
  }

  QueuedClaim _queuedFromJson(Map<String, dynamic> json) {
    return QueuedClaim(
      claim: _claimFromJson(json['claim'] as Map<String, dynamic>),
      queuedAt: DateTime.parse(json['queued_at'] as String),
    );
  }

  Map<String, dynamic> _queuedToJson(QueuedClaim item) {
    return {
      'queued_at': item.queuedAt.toIso8601String(),
      'claim': _claimToJson(item.claim),
    };
  }
}

class QueuedClaim {
  final Claim claim;
  final DateTime queuedAt;

  const QueuedClaim({
    required this.claim,
    required this.queuedAt,
  });
}
