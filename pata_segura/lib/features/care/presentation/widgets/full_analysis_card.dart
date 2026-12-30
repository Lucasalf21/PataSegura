import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pata_segura/features/health/data/models/health_analysis_model.dart';

class FullAnalysisCard extends StatelessWidget {
  final String? analysis;
  final bool isLoading;

  const FullAnalysisCard({
    super.key,
    this.analysis,
    required this.isLoading,
  });

  HealthAnalysisModel? _parseAnalysis(String? analysisJson) {
    if (analysisJson == null) return null;
    try {
      final jsonData = jsonDecode(analysisJson);
      return HealthAnalysisModel.fromJson(jsonData);
    } catch (e) {
      return null;
    }
  }

  Color _getSeverityColor(String? severity) {
    switch (severity?.toLowerCase()) {
      case 'high':
        return const Color(0xFFEB5757); // Red
      case 'medium':
        return const Color(0xFFF59E0B); // Orange
      case 'low':
        return const Color(0xFFD4A500); // Dark yellow
      default:
        return const Color(0xFF2E7D32); // Modern green
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsedAnalysis = _parseAnalysis(analysis);
    final isAlert = parsedAnalysis?.isAlert ?? false;
    final severityColor = _getSeverityColor(parsedAnalysis?.severity);
    final containerColor = isAlert ? severityColor.withValues(alpha: 0.08) : const Color(0xFFE8F5E9);
    final borderColor = isAlert ? severityColor.withValues(alpha: 0.3) : const Color(0xFFC8E6C9);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: containerColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isAlert ? severityColor : const Color(0xFF2E7D32),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isAlert ? Icons.warning_amber_rounded : Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isAlert ? 'AI HEALTH ALERT' : 'AI HEALTH INSIGHT',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.5,
                          color: isAlert ? severityColor : const Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                    if (isAlert && parsedAnalysis?.severity != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: severityColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          parsedAnalysis?.severity?.toUpperCase() ?? 'UNKNOWN',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: severityColor,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (isLoading)
                  Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: severityColor),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'AI is analyzing latest telemetry...',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  )
                else ...[
                  Text(
                    parsedAnalysis?.headline ?? 'Analysis',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2C3E50),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    parsedAnalysis?.fullAnalysis ?? 'No analysis available.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.6,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Action Steps
          if (!isLoading && isAlert && parsedAnalysis?.actionSteps != null && parsedAnalysis!.actionSteps!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recommended Actions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2C3E50),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...parsedAnalysis!.actionSteps!.asMap().entries.map((entry) {
                    final index = entry.key + 1;
                    final step = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: BoxDecoration(
                              color: severityColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: severityColor.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: Center(
                              child: Text(
                                '$index',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              step,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: Color(0xFF2C3E50),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

          // Follow-up info
          if (!isLoading && isAlert && parsedAnalysis?.followUpTime != null)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, color: Colors.blue.shade700, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Follow-up check in ${parsedAnalysis!.followUpTime} minutos',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade900,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
