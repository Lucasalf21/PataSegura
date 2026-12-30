import 'package:pata_segura/features/health/domain/entities/health_analysis.dart';

class HealthAnalysisModel extends HealthAnalysis {
  HealthAnalysisModel({
    required super.type,
    super.severity,
    required super.headline,
    required super.fullAnalysis,
    super.actionSteps,
    super.followUpTime,
    super.recommendation,
  });

  factory HealthAnalysisModel.fromJson(Map<String, dynamic> json) {
    return HealthAnalysisModel(
      type: json['type'] ?? 'INFO',
      severity: json['severity'],
      headline: json['headline'] ?? 'Health Analysis',
      fullAnalysis: json['fullAnalysis'] ?? 'No analysis available',
      actionSteps: json['actionSteps'] != null
          ? List<String>.from(json['actionSteps'])
          : null,
      followUpTime: json['followUpTime'],
      recommendation: json['recommendation'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'severity': severity,
      'headline': headline,
      'fullAnalysis': fullAnalysis,
      'actionSteps': actionSteps,
      'followUpTime': followUpTime,
      'recommendation': recommendation,
    };
  }
}
