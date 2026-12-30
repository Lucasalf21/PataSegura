class TriageResult {
  final String severity; // low | medium | high
  final List<String> visibleSigns;
  final String recommendation; // monitor | tele-vet | urgent vet visit
  final String disclaimer;
  final DateTime? timestamp;
  final String? petName;

  TriageResult({
    required this.severity,
    required this.visibleSigns,
    required this.recommendation,
    required this.disclaimer,
    this.timestamp,
    this.petName,
  });

  factory TriageResult.fromJson(Map<String, dynamic> json) {
    return TriageResult(
      severity: json['severity'] ?? 'unknown',
      visibleSigns: List<String>.from(json['visible_signs'] ?? []),
      recommendation: json['recommendation'] ?? 'monitor',
      disclaimer: json['disclaimer'] ?? 'Preliminary triage only, not a diagnosis.',
      timestamp: json['timestamp'] != null ? DateTime.tryParse(json['timestamp']) : null,
      petName: json['petName'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'severity': severity,
      'visible_signs': visibleSigns,
      'recommendation': recommendation,
      'disclaimer': disclaimer,
      if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
      if (petName != null) 'petName': petName,
    };
  }
}
