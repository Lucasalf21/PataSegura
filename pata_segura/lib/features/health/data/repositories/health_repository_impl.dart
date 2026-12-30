import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pata_segura/features/health/domain/repositories/health_repository.dart';
import 'package:pata_segura/features/health/data/models/health_analysis_model.dart';
import 'package:pata_segura/data/remote/supabase_service.dart';

class HealthRepositoryImpl implements HealthRepository {
  @override
  Future<String?> analyzePetHealth(String dogId, Map<String, dynamic> pet) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'ai_analysis_$dogId';
    final now = DateTime.now().millisecondsSinceEpoch;
    
    // Check cache (valid for 30 minutes to ensure fresh alerts but save quota)
    final cachedData = prefs.getString(cacheKey);
    final lastUpdate = prefs.getInt('${cacheKey}_time') ?? 0;
    
    if (cachedData != null && (now - lastUpdate) < 1800000) {
      print('Returning cached AI analysis for $dogId');
      return cachedData;
    }

    // Busca de telemetria via Supabase
    final telemetry = await SupabaseService.getLatestTelemetry(dogId);
    if (telemetry == null) return null;

    final history = await SupabaseService.getTelemetryHistory(dogId);
    final flags = _detectFlags(telemetry, history);

    final prompt = _buildHealthPrompt(
      pet: pet,
      latestTelemetry: telemetry,
      history: history,
      flags: flags,
    );

    try {
      final model = GenerativeModel(
        model: 'gemini-flash-latest',
        apiKey: dotenv.get('GEMINI_API_KEY'),
      );

      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text ?? '';
      
      print('Raw AI Response: $responseText');
      
      String result;
      // Try to parse as JSON, fallback to legacy format
      try {
        final jsonStr = responseText.trim();
        final jsonData = jsonDecode(jsonStr);
        result = jsonEncode(jsonData); // Return JSON string
      } catch (e) {
        // Legacy format: convert to new structure
        final isAlert = responseText.startsWith('[ALERT]');
        final legacyResponse = {
          'type': isAlert ? 'ALERT' : 'INFO',
          'severity': isAlert ? 'medium' : null,
          'headline': isAlert ? 'Health Alert Detected' : 'Health Status Normal',
          'fullAnalysis': responseText,
          'actionSteps': null,
          'followUpTime': isAlert ? 120 : null,
          'recommendation': isAlert ? 'monitor' : null,
        };
        result = jsonEncode(legacyResponse);
      }

      // Save to cache
      await prefs.setString(cacheKey, result);
      await prefs.setInt('${cacheKey}_time', now);
      
      return result;
    } catch (e) {
      print('AI Analysis Error: $e');
      // If quota exceeded, return cached data even if old
      return cachedData;
    }
  }

  String _buildHealthPrompt({
    required Map<String, dynamic>? pet,
    required Map<String, dynamic>? latestTelemetry,
    required List<Map<String, dynamic>> history,
    required List<String> flags,
  }) {
    final petName = pet?['name'] ?? 'the pet';
    final breed = pet?['breed'] ?? 'unknown';
    final age = pet?['age']?.toString() ?? 'unknown';

    final latest = latestTelemetry == null
        ? 'no latest telemetry'
        : {
            'heart_rate':
                latestTelemetry['heart_rate'] ?? latestTelemetry['hr'],
            'temperature': latestTelemetry['temperature'] ?? latestTelemetry['temp'],
            'stress': latestTelemetry['stress'] ?? latestTelemetry['stress_level'],
            'activity': latestTelemetry['activity'] ??
                latestTelemetry['activity_state'] ??
                latestTelemetry['activity_status'],
            'sleep': latestTelemetry['sleep_hours'] ?? latestTelemetry['sleep'],
            'timestamp': latestTelemetry['created_at'] ??
                latestTelemetry['event_timestamp'] ??
                latestTelemetry['timestamp'],
          }.toString();

    final recentHistory = history.reversed.take(12).map((row) {
      return {
        'hr': row['heart_rate'] ?? row['hr'],
        'temp': row['temperature'] ?? row['temp'],
        'stress': row['stress'] ?? row['stress_level'],
        'activity':
            row['activity'] ?? row['activity_state'] ?? row['activity_status'],
        'timestamp':
            row['created_at'] ?? row['event_timestamp'] ?? row['timestamp'],
      };
    }).toList();

    return '''
You are an expert veterinary assistant AI embedded in the "Pata Segura" app.
Your task is to analyze pet telemetry data and respond with structured JSON.

Rules:
- Always respond in English.
- Respond with ONLY valid JSON (no markdown, no explanations).
- "type" must be "INFO" or "ALERT".
- "severity" is "low" | "medium" | "high" (null for INFO).
- "headline" is a short one-line summary.
- "fullAnalysis" is a practical paragraph (no markdown, no bold).
- "actionSteps" is an array of steps (null for INFO).
- "followUpTime" is minutes to check again (null for INFO).
- "recommendation" is "monitor" | "tele-vet" | "urgent" (null for INFO).

Example 1 [ALERT]:
Input: High temp (39.5), High HR (140), Low activity
Output: {"type":"ALERT","severity":"medium","headline":"Elevated temperature and heart rate detected","fullAnalysis":"Max has an elevated temperature and high heart rate, along with low activity. Please offer him fresh water and monitor him closely. If these signs persist, contact your veterinarian promptly.","actionSteps":["Offer fresh water","Keep calm and quiet","Monitor for changes"],"followUpTime":120,"recommendation":"monitor"}

Example 2 [INFO]:
Input: Low activity, sleeping more.
Output: {"type":"INFO","severity":null,"headline":"Pet is resting normally","fullAnalysis":"Luna has been less active and sleeping more than usual today. This is normal behavior. Ensure she is eating well. Monitor if the lethargy continues.","actionSteps":null,"followUpTime":null,"recommendation":null}

Current Data:
Pet: $petName ($breed, $age years old)
Detected Flags: ${flags.isNotEmpty ? flags.join(', ') : 'None'}
Latest Telemetry: $latest
Recent Telemetry History: $recentHistory
''';
  }

  List<String> _detectFlags(Map<String, dynamic>? latest, List<Map<String, dynamic>> history) {
    final flags = <String>[];

    double? parseNum(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      if (v is String) {
        return double.tryParse(v);
      }
      return null;
    }

    final hr = parseNum(latest?['heart_rate'] ?? latest?['hr']);
    final temp = parseNum(latest?['temperature'] ?? latest?['temp']);
    final activity = latest?['activity'] ?? latest?['activity_state'] ?? latest?['activity_status'];

    if (hr != null) {
      if (hr > 160) flags.add('very high heart rate');
      else if (hr > 120) flags.add('high heart rate');
      else if (hr < 50) flags.add('low heart rate');
    }

    if (temp != null) {
      if (temp > 39.0) flags.add('elevated temperature');
      else if (temp < 36.0) flags.add('low temperature');
    }

    if (activity != null) {
      final a = activity.toString().toLowerCase();
      if (a.contains('inactive') || a.contains('none') || a == '0') {
        flags.add('low activity');
      }
    }

    if (history.isEmpty) flags.add('insufficient history');

    return flags;
  }

  @override
  Future<Map<String, dynamic>> calculateWellbeingScore(String dogId, Map<String, dynamic> pet) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'wellbeing_score_$dogId';
    final now = DateTime.now().millisecondsSinceEpoch;
    
    // Check cache (valid for 8 hours to save API quota)
    final cachedData = prefs.getString(cacheKey);
    final lastUpdate = prefs.getInt('${cacheKey}_time') ?? 0;
    
    if (cachedData != null && (now - lastUpdate) < 28800000) {
      try {
        print('Returning cached wellbeing score for $dogId');
        final data = jsonDecode(cachedData) as Map<String, dynamic>;
        data['last_updated'] = lastUpdate;
        data['hasData'] = data['hasData'] ?? true;
        return data;
      } catch (e) {
        print('Error decoding cached wellbeing score: $e');
      }
    }

    final telemetry = await SupabaseService.getLatestTelemetry(dogId);
    if (telemetry == null) {
      return {
        'hasData': false,
        'totalScore': null,
        'last_updated': null,
        'heart_rate': {'ideal': '-', 'real': '-', 'score': null},
        'sleep': {'ideal': '-', 'real': '-', 'score': null},
        'activity': {'ideal': '-', 'real': '-', 'score': null},
        'temperature': {'ideal': '-', 'real': '-', 'score': null},
        'food_weight': {'ideal': '-', 'real': '-', 'score': null},
      };
    }

    final petName = pet['name'] ?? 'the pet';
    final breed = pet['breed'] ?? 'unknown';
    final age = pet['age']?.toString() ?? 'unknown';

    final prompt = '''
You are an expert veterinary AI. Evaluate the wellbeing of a dog based on its latest telemetry data.
Dog: $petName, Breed: $breed, Age: $age years.

Latest Telemetry:
$telemetry

Consider the pet's CURRENT activity state. For example, if the pet is running or active, a higher heart rate is considered normal and ideal. If the pet is resting, the heart rate should be lower. 
The score for each category should be calculated based on how close the real value is to the ideal value for the pet's specific conditions (breed, age, activity level).

Provide the ideal value, the real value (extracted or estimated from telemetry/data), and a score from 0 to 100 for each of the 5 categories.

Respond ONLY with valid JSON in this exact format, with no other text:
{
  "heart_rate": { "ideal": "70-120 bpm", "real": "110 bpm", "score": 90 },
  "sleep": { "ideal": "12-14 hours", "real": "10 hours", "score": 75 },
  "activity": { "ideal": "High", "real": "Normal", "score": 80 },
  "temperature": { "ideal": "38-39 °C", "real": "38.4 °C", "score": 100 },
  "food_weight": { "ideal": "Healthy", "real": "Healthy", "score": 100 }
}
''';

    try {
      final model = GenerativeModel(
        model: 'gemini-flash-latest',
        apiKey: dotenv.get('GEMINI_API_KEY'),
      );

      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text ?? '';
      
      final jsonStr = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      final jsonData = jsonDecode(jsonStr);

      final hr = jsonData['heart_rate'] ?? {};
      final sleep = jsonData['sleep'] ?? {};
      final activity = jsonData['activity'] ?? {};
      final temp = jsonData['temperature'] ?? {};
      final food = jsonData['food_weight'] ?? {};

      final hrScore = (hr['score'] as num?)?.toDouble() ?? 85.0;
      final sleepScore = (sleep['score'] as num?)?.toDouble() ?? 85.0;
      final activityScore = (activity['score'] as num?)?.toDouble() ?? 85.0;
      final tempScore = (temp['score'] as num?)?.toDouble() ?? 85.0;
      final foodScore = (food['score'] as num?)?.toDouble() ?? 85.0;

      final totalScore = (hrScore * 0.30) +
                         (sleepScore * 0.20) +
                         (activityScore * 0.25) +
                         (tempScore * 0.15) +
                         (foodScore * 0.10);

      final result = {
        'hasData': true,
        'totalScore': totalScore.round(),
        'heart_rate': hr,
        'sleep': sleep,
        'activity': activity,
        'temperature': temp,
        'food_weight': food,
      };

      // Save to cache
      await prefs.setString(cacheKey, jsonEncode(result));
      await prefs.setInt('${cacheKey}_time', now);

      result['last_updated'] = now;
      return result;
    } catch (e) {
      print('Wellbeing Score Error: $e');
      
      // On error (e.g. quota exceeded), try to return the cached data if available, even if old
      if (cachedData != null) {
        try {
          print('Returning expired cached wellbeing score due to error');
          final data = jsonDecode(cachedData) as Map<String, dynamic>;
          data['last_updated'] = lastUpdate;
          data['hasData'] = data['hasData'] ?? true;
          return data;
        } catch (_) {}
      }

      return {
        'hasData': false,
        'totalScore': null,
        'last_updated': null,
        'heart_rate': {'ideal': '-', 'real': '-', 'score': null},
        'sleep': {'ideal': '-', 'real': '-', 'score': null},
        'activity': {'ideal': '-', 'real': '-', 'score': null},
        'temperature': {'ideal': '-', 'real': '-', 'score': null},
        'food_weight': {'ideal': '-', 'real': '-', 'score': null},
      };
    }
  }
}
