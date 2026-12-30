import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';
import 'package:pata_segura/features/health/data/repositories/health_repository_impl.dart';

final wellbeingProvider = FutureProvider.family<Map<String, dynamic>, Pet>((ref, pet) async {
  final dogId = pet.telemetryDogId ?? pet.id.toString();
  final prefs = await SharedPreferences.getInstance();
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final cacheKey = 'wellbeing_v2_$dogId';

  final cachedDataStr = prefs.getString(cacheKey);
  if (cachedDataStr != null) {
    try {
      final cachedMap = jsonDecode(cachedDataStr);
      if (cachedMap['date'] == today) {
        return cachedMap['data'] as Map<String, dynamic>;
      }
    } catch (e) {
      // Ignore cache errors
    }
  }

  final healthRepo = HealthRepositoryImpl();
  final petMap = {
    'name': pet.name,
    'breed': pet.breed,
    'age': pet.age,
  };
  
  final result = await healthRepo.calculateWellbeingScore(dogId, petMap);
  
  await prefs.setString(cacheKey, jsonEncode({
    'date': today,
    'data': result,
  }));

  return result;
});
