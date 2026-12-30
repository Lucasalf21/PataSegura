import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/ux-agent/domain/entities/underwriting_policy_quote.dart';
import 'package:pata_segura/features/ux-agent/domain/repositories/underwriting_repository.dart';

class UnderwritingRepositoryImpl implements UnderwritingRepository {
  final SupabaseClient _client;

  UnderwritingRepositoryImpl(this._client);

  @override
  Future<UnderwritingPolicyQuote> generatePolicyQuote({required int petId}) async {
    try {
      final response = await _client.functions.invoke(
        'underwriting',
        body: {'petId': petId},
      );

      final data = response.data;
      if (data is Map) {
        return UnderwritingPolicyQuote.fromJson(
          _flattenResponse(Map<String, dynamic>.from(data)),
        );
      }

      throw Exception('Unexpected underwriting response');
    } on FunctionException catch (error) {
      final message = error.toString();
      if (error.status == 404 || message.contains('Requested function was not found')) {
        throw Exception(
          'The underwriting function is not deployed in Supabase yet. Deploy supabase/functions/underwriting and try again.',
        );
      }

      rethrow;
    }
  }

  @override
  Future<List<UnderwritingPolicyQuote>> fetchAssessmentHistory({required int petId}) async {
    final response = await _client
        .from('insurance_policies')
        .select('*,risk_assessment:risk_assessments(risk_score,risk_band,subscription_plan,telemetry_dog_id,biometrics_snapshot)')
        .eq('pet_id', petId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => UnderwritingPolicyQuote.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Map<String, dynamic> _flattenResponse(Map<String, dynamic> response) {
    final riskAssessment = response['risk_assessment'];
    final insurancePolicy = response['insurance_policy'];
    final recommendation = response['uw_recommendation'];

    final flat = <String, dynamic>{};

    if (riskAssessment is Map) {
      flat.addAll(Map<String, dynamic>.from(riskAssessment));
    }

    if (insurancePolicy is Map) {
      flat.addAll(Map<String, dynamic>.from(insurancePolicy));
    }

    if (recommendation is Map) {
      flat['uw_recommendation'] = Map<String, dynamic>.from(recommendation);
    }

    flat['policy_summary'] =
        flat['policy_summary'] ?? response['policy_summary'] ?? '';
    flat['rationale'] = flat['rationale'] ?? response['rationale'] ?? '';
    flat['monthly_premium'] =
        flat['monthly_premium'] ?? response['monthly_premium'] ?? 0;
    flat['coverage_limit'] =
        flat['coverage_limit'] ?? response['coverage_limit'] ?? 0;
    flat['deductible'] = flat['deductible'] ?? response['deductible'] ?? 0;

    return flat;
  }
}