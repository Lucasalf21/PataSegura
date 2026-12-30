import 'dart:typed_data';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';

abstract class PetRepository {
  Future<List<Pet>> getPets();

  Future<Pet?> getPetById(int id);

  Future<int> savePet(Map<String, dynamic> data, {int? id});

  Future<void> deletePet(int id);

  Future<String> uploadPetImage(int petId, Uint8List bytes);
}
