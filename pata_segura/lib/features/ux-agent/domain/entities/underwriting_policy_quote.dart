class UnderwritingPolicyQuote {
  final String? id;
  final int petId;
  final String subscriptionPlan;
  final String? telemetryDogId;
  final int riskScore;
  final String riskBand;
  final String recommendedPlan;
  final double monthlyPremium;
  final double coverageLimit;
  final double deductible;
  final String policySummary;
  final String rationale;
  final Map<String, dynamic> biometricsSnapshot;
  final Map<String, dynamic> policyPayload;
  final DateTime? createdAt;

  const UnderwritingPolicyQuote({
    this.id,
    required this.petId,
    required this.subscriptionPlan,
    this.telemetryDogId,
    required this.riskScore,
    required this.riskBand,
    required this.recommendedPlan,
    required this.monthlyPremium,
    required this.coverageLimit,
    required this.deductible,
    required this.policySummary,
    required this.rationale,
    required this.biometricsSnapshot,
    required this.policyPayload,
    this.createdAt,
  });

  factory UnderwritingPolicyQuote.fromJson(Map<String, dynamic> json) {
    final riskAssessment = json['risk_assessment'] as Map?;
    final policyPayload = Map<String, dynamic>.from(
      json['policy_payload'] as Map? ?? const {},
    );

    return UnderwritingPolicyQuote(
      id: json['id']?.toString(),
      petId: (json['pet_id'] as num?)?.toInt() ?? 0,
      subscriptionPlan:
          json['subscription_plan']?.toString() ??
          riskAssessment?['subscription_plan']?.toString() ??
          policyPayload['subscription_plan']?.toString() ??
          'basic',
      telemetryDogId: json['telemetry_dog_id']?.toString(),
       riskScore:
          (json['risk_score'] as num?)?.toInt() ??
          (riskAssessment?['risk_score'] as num?)?.toInt() ??
          (policyPayload['risk_score'] as num?)?.toInt() ??
          0,
      riskBand:
          json['risk_band']?.toString() ??
          riskAssessment?['risk_band']?.toString() ??
          policyPayload['risk_band']?.toString() ??
          'moderate',
      recommendedPlan: json['recommended_plan']?.toString() ?? 'basic',
      monthlyPremium: (json['monthly_premium'] as num?)?.toDouble() ?? 0,
      coverageLimit: (json['coverage_limit'] as num?)?.toDouble() ?? 0,
      deductible: (json['deductible'] as num?)?.toDouble() ?? 0,
      policySummary: json['policy_summary']?.toString() ?? '',
      rationale: json['rationale']?.toString() ?? '',
      biometricsSnapshot: Map<String, dynamic>.from(
        json['biometrics_snapshot'] as Map? ??
            riskAssessment?['biometrics_snapshot'] as Map? ??
            policyPayload['biometrics_snapshot'] as Map? ??
            const {},
      ),
      policyPayload: policyPayload,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}