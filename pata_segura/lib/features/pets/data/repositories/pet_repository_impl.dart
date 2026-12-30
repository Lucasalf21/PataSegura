import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';
import 'package:pata_segura/features/pets/domain/repositories/pet_repository.dart';

class PetRepositoryImpl implements PetRepository {
  final SupabaseClient _client;
  PetRepositoryImpl(this._client);

  @override
  Future<List<Pet>> getPets() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('pets')
        .select()
        .eq('owner_id', user.id)
        .order('created_at', ascending: false);

    return (response as List).map((json) => _mapToPet(json)).toList();
  }

  @override
  Future<Pet?> getPetById(int id) async {
    try {
      final response = await _client
          .from('pets')
          .select()
          .eq('id', id)
          .single();

      return _mapToPet(response);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<int> savePet(Map<String, dynamic> data, {int? id}) async {
    if (id != null) {
      await _client.from('pets').update(data).eq('id', id);
      return id;
    } else {
      data['owner_id'] = _client.auth.currentUser!.id;
      final response = await _client
          .from('pets')
          .insert(data)
          .select('id')
          .single();
      return response['id'] as int;
    }
  }

  @override
  Future<void> deletePet(int id) async {
    await _client.from('pets').delete().eq('id', id);
  }

  @override
  Future<String> uploadPetImage(int petId, Uint8List bytes) async {
    final userId = _client.auth.currentUser!.id;
    final filePath = '$userId/$petId.jpg';

    await _client.storage.from('pet-images').uploadBinary(
      filePath,
      bytes,
      fileOptions: const FileOptions(
        contentType: 'image/jpeg',
        upsert: true,
      ),
    );

    final url = _client.storage.from('pet-images').getPublicUrl(filePath);
    return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  Pet _mapToPet(Map<String, dynamic> json) {
    return Pet(
      id: json['id'],
      name: json['name'] ?? '',
      breed: json['breed'] ?? '',
      animalType: json['animal_type'] ?? 'dog',
      weight: (json['weight'] as num?)?.toDouble(),
      age: json['age'] as int?,
      telemetryDogId: json['telemetry_dog_id'],
      ownerId: json['owner_id'] ?? '',
      profileImageUrl: json['profile_image_url'] as String?,
    );
  }
}
