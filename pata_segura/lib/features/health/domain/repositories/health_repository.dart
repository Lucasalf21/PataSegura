abstract class HealthRepository {
  Future<String?> analyzePetHealth(String dogId, Map<String, dynamic> pet);
  Future<Map<String, dynamic>> calculateWellbeingScore(String dogId, Map<String, dynamic> pet);
}