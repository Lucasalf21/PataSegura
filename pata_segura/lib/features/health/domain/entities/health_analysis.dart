class HealthAnalysis {
  final String type; // "INFO" or "ALERT"
  final String? severity; // "low" | "medium" | "high" | null
  final String headline;
  final String fullAnalysis;
  final List<String>? actionSteps;
  final int? followUpTime; // in minutes
  final String? recommendation; // "monitor" | "tele-vet" | "urgent" | null

  HealthAnalysis({
    required this.type,
    this.severity,
    required this.headline,
    required this.fullAnalysis,
    this.actionSteps,
    this.followUpTime,
    this.recommendation,
  });

  bool get isAlert => type == 'ALERT';
  bool get isInfo => type == 'INFO';
}
