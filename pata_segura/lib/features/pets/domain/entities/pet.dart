class Pet {
  final int id;
  final String name;
  final String breed;
  final String animalType;
  final double? weight;
  final int? age;
  final String? telemetryDogId;
  final String ownerId;
  final String? profileImageUrl;

  const Pet({
    required this.id,
    required this.name,
    required this.breed,
    required this.animalType,
    this.weight,
    this.age,
    this.telemetryDogId,
    required this.ownerId,
    this.profileImageUrl,
  });

  Pet copyWith({
    int? id,
    String? name,
    String? breed,
    String? animalType,
    double? weight,
    int? age,
    String? telemetryDogId,
    String? ownerId,
    String? profileImageUrl,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      breed: breed ?? this.breed,
      animalType: animalType ?? this.animalType,
      weight: weight ?? this.weight,
      age: age ?? this.age,
      telemetryDogId: telemetryDogId ?? this.telemetryDogId,
      ownerId: ownerId ?? this.ownerId,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }
}