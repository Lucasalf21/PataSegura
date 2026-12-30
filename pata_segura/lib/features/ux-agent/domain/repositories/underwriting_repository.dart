import 'package:pata_segura/features/ux-agent/domain/entities/underwriting_policy_quote.dart';

abstract class UnderwritingRepository {
  Future<UnderwritingPolicyQuote> generatePolicyQuote({required int petId});

  Future<List<UnderwritingPolicyQuote>> fetchAssessmentHistory({required int petId});
}