import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/triage/domain/entities/triage_result.dart';
import 'package:pata_segura/features/triage/domain/repositories/triage_repository.dart';

class TriageRepositoryImpl implements TriageRepository {
  final SupabaseClient _client;
  static const String _historyKey = 'triage_history';

  TriageRepositoryImpl(this._client);

  @override
  Future<TriageResult> analyzePetImage(String base64Image) async {
    try {
      final response = await _client.functions.invoke(
        'triage',
        body: {'image': base64Image},
      );

      final result = TriageResult.fromJson(response.data as Map<String, dynamic>);
      return result;
    } catch (e) {
      throw Exception('Failed to analyze image: $e');
    }
  }

  @override
  Future<List<TriageResult>> getTriageHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getStringList(_historyKey) ?? [];
      return historyJson.map((item) {
        return TriageResult.fromJson(jsonDecode(item) as Map<String, dynamic>);
      }).toList();
    } catch (e) {
      print('Error getting triage history: $e');
      return [];
    }
  }

  @override
  Future<void> saveTriageResult(TriageResult result) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final history = await getTriageHistory();
      
      // Keep only last 50 assessments to optimize local storage
      history.insert(0, result);
      if (history.length > 50) {
        history.removeRange(50, history.length);
      }
      
      final historyJson = history.map((item) => jsonEncode(item.toJson())).toList();
      await prefs.setStringList(_historyKey, historyJson);
    } catch (e) {
      print('Error saving triage result: $e');
    }
  }

  @override
  Future<void> clearTriageHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_historyKey);
    } catch (e) {
      print('Error clearing triage history: $e');
    }
  }
}
