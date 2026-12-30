import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:pata_segura/features/claims/domain/entities/claim_extraction.dart';

class ClaimsAiService {
  final GenerativeModel _model;

  ClaimsAiService({required String apiKey})
      : _model = GenerativeModel(
          model: 'gemini-flash-latest',
          apiKey: apiKey,
        );

  Future<ClaimExtraction> extractInvoiceData(Uint8List imageBytes) async {
    final response = await _model.generateContent([
      Content.multi([
        TextPart(_buildPrompt()),
        DataPart('image/jpeg', imageBytes),
      ]),
    ]);

    final raw = response.text ?? '';
    final jsonStr = _stripCodeFence(raw);
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;

    return _validateAndNormalize(data);
  }

  String _buildPrompt() {
    return '''
You are an insurance claims assistant. Extract structured data from a veterinary invoice image.

Return ONLY valid JSON with these keys:
- clinic_nif: string
- total_amount: number
- description: string

Rules:
- Do not add markdown, backticks, or explanations.
- If a field is missing, infer the most likely value from the invoice.
- Use dot as decimal separator.

Example:
{"clinic_nif":"502123456","total_amount":123.45,"description":"Consultation + medication for gastroenteritis"}
''';
  }

  String _stripCodeFence(String input) {
    var text = input.trim();
    if (text.startsWith('```')) {
      text = text.replaceAll('```json', '').replaceAll('```', '').trim();
    }
    return text;
  }

  ClaimExtraction _validateAndNormalize(Map<String, dynamic> data) {
    final clinicNif = (data['clinic_nif'] ?? data['clinicNif'])?.toString();
    final description = (data['description'] ?? data['diagnosis'])?.toString();
    final amount = _parseAmount(data['total_amount'] ?? data['totalAmount']);

    if (clinicNif == null || clinicNif.trim().isEmpty) {
      throw Exception('Missing clinic_nif in AI response');
    }
    if (description == null || description.trim().isEmpty) {
      throw Exception('Missing description in AI response');
    }
    if (amount == null) {
      throw Exception('Missing total_amount in AI response');
    }

    return ClaimExtraction(
      clinicNif: clinicNif.trim(),
      totalAmount: amount,
      description: description.trim(),
    );
  }

  double? _parseAmount(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value
          .replaceAll(RegExp(r'[^0-9,\.]'), '')
          .replaceAll(',', '.');
      return double.tryParse(cleaned);
    }
    return null;
  }
}
