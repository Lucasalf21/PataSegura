import 'package:pata_segura/features/triage/domain/entities/triage_result.dart';

abstract class TriageRepository {
  Future<TriageResult> analyzePetImage(String base64Image);
  Future<List<TriageResult>> getTriageHistory();
  Future<void> saveTriageResult(TriageResult result);
  Future<void> clearTriageHistory();
}
