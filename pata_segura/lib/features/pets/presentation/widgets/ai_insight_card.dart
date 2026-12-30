import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pata_segura/features/health/data/models/health_analysis_model.dart';

class AiInsightCard extends StatelessWidget {
  final String? analysis;
  final bool isLoading;
  final bool vetVisitRecommended;
  final VoidCallback? onMoreInfo;

  const AiInsightCard({
    super.key,
    this.analysis,
    required this.isLoading,
    this.vetVisitRecommended = false,
    this.onMoreInfo,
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
        return const Color(0xFF3A7E5E); // Default green for info
    }
  }

  Color _getBoxColor(bool isAlert, String? severity) {
    if (!isAlert) return const Color(0xFFE7F2EB); // Default info box
    final severityColor = _getSeverityColor(severity);
    return severityColor.withValues(alpha: 0.1);
  }

  String _withTrailingPeriod(String text) {
    final trimmed = text.trimRight();
    return trimmed.endsWith('.') ? trimmed : '$trimmed.';
  }

  @override
  Widget build(BuildContext context) {
    final parsedAnalysis = _parseAnalysis(analysis);
    final isAlert = parsedAnalysis?.isAlert ?? false;
    final headline =
        parsedAnalysis?.headline ?? analysis ?? 'No analysis available.';
    final displayText = isAlert && vetVisitRecommended
        ? '$headline. A vet visit is recommended.'
        : headline;
    final bodyText = isAlert ? _withTrailingPeriod(displayText) : displayText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getBoxColor(isAlert, parsedAnalysis?.severity),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAlert
              ? _getSeverityColor(parsedAnalysis?.severity)
              : const Color(0xFF3A7E5E),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAlert ? Icons.warning_amber_rounded : Icons.auto_awesome,
                color: isAlert
                    ? _getSeverityColor(parsedAnalysis?.severity)
                    : const Color(0xFF3A7E5E),
              ),
              const SizedBox(width: 8),
              Text(
                isAlert ? 'AI HEALTH ALERT' : 'AI HEALTH INSIGHT',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isAlert
                      ? _getSeverityColor(parsedAnalysis?.severity)
                      : const Color(0xFF3A7E5E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoading)
            const Text(
              'AI is analyzing latest telemetry...',
              style: TextStyle(fontStyle: FontStyle.italic),
            )
          else
            Text(bodyText, style: const TextStyle(fontSize: 15)),
          if (!isLoading && analysis != null && onMoreInfo != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isAlert
                        ? _getSeverityColor(parsedAnalysis?.severity)
                        : const Color(0xFF3A7E5E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                  ),
                  onPressed: onMoreInfo,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text(
                    'More Info',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
