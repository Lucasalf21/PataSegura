import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:pata_segura/core/di/providers.dart';
import 'package:pata_segura/features/pets/domain/entities/pet.dart';

class AddPetScreen extends ConsumerStatefulWidget {
  final Pet? pet;
  const AddPetScreen({super.key, this.pet});

  @override
  ConsumerState<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends ConsumerState<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _weightController;
  late TextEditingController _ageController;
  late TextEditingController _telemetryDogIdController;
  final String _animalType = 'dog';
  String? _selectedBreed;
  bool _isLoading = false;
  XFile? _pickedImage;

  static const List<String> _dogBreeds = [
    'Labrador Retriever',
    'German Shepherd',
    'Golden Retriever',
    'French Bulldog',
    'Bulldog',
    'Poodle',
    'Beagle',
    'Rottweiler',
    'Dachshund',
    'Boxer',
    'Siberian Husky',
    'Great Dane',
    'Chihuahua',
    'Pug',
    'Shih Tzu',
    'Border Collie',
    'Cocker Spaniel',
    'Yorkshire Terrier',
    'Mixed Breed (Dog)',
  ];

  List<String> _getBreedList() {
    final List<String> baseList = _dogBreeds;
    final existingBreed = widget.pet?.breed;
    if (existingBreed != null &&
        existingBreed.isNotEmpty &&
        widget.pet?.animalType == _animalType &&
        !baseList.contains(existingBreed)) {
      return [existingBreed, ...baseList];
    }
    return baseList;
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.pet?.name);
    _weightController = TextEditingController(
      text: widget.pet?.weight?.toString() ?? '',
    );
    _ageController = TextEditingController(
      text: widget.pet?.age?.toString() ?? '',
    );
    _telemetryDogIdController = TextEditingController(
      text: widget.pet?.telemetryDogId ?? '',
    );
    _selectedBreed = widget.pet?.breed;
    if (_selectedBreed != null && _selectedBreed!.isEmpty) {
      _selectedBreed = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _telemetryDogIdController.dispose();
    super.dispose();
  }

  double? _parseWeight() {
    final raw = _weightController.text.trim();
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  int? _parseAge() {
    final raw = _ageController.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  Future<void> _showImageSourceSheet() async {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source);
    if (file == null) return;

    final cropped = await ImageCropper().cropImage(
      sourcePath: file.path,
      compressQuality: 85,
      maxWidth: 512,
      maxHeight: 512,
      uiSettings: [
        AndroidUiSettings(
          cropStyle: CropStyle.circle,
          toolbarTitle: 'Crop Photo',
          lockAspectRatio: true,
        ),
      ],
    );
    if (cropped == null) return;
    setState(() => _pickedImage = XFile(cropped.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final telemetryDogId = _telemetryDogIdController.text.trim();
    final data = {
      'name': _nameController.text.trim(),
      'breed': _selectedBreed ?? '',
      'animal_type': _animalType,
      'weight': _parseWeight(),
      'age': _parseAge(),
      'telemetry_dog_id': telemetryDogId.isEmpty ? null : telemetryDogId,
    };

    try {
      final repo = ref.read(petRepositoryProvider);
      final petId = await repo.savePet(data, id: widget.pet?.id);

      if (_pickedImage != null) {
        final bytes = await _pickedImage!.readAsBytes();
        final imageUrl = await repo.uploadPetImage(petId, bytes);
        await repo.savePet({'profile_image_url': imageUrl}, id: petId);
      }

      if (mounted) Navigator.pop(context, petId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade800,
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? backgroundImage;
    if (_pickedImage != null) {
      backgroundImage = FileImage(File(_pickedImage!.path));
    } else if (widget.pet?.profileImageUrl != null) {
      backgroundImage = NetworkImage(widget.pet!.profileImageUrl!);
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.pet != null ? 'Edit Pet' : 'New Pet')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: GestureDetector(
                onTap: _showImageSourceSheet,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 56,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: backgroundImage,
                      child: backgroundImage == null
                          ? Icon(
                              Icons.pets,
                              size: 40,
                              color: Colors.grey.shade500,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: const Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.pets),
              ),
              validator: (v) => v!.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedBreed,
              decoration: const InputDecoration(
                labelText: 'Dogs Breed',
                border: OutlineInputBorder(),
              ),
              items: _getBreedList().map((breed) {
                return DropdownMenuItem<String>(
                  value: breed,
                  child: Text(breed),
                );
              }).toList(),
              onChanged: (val) {
                setState(() {
                  _selectedBreed = val;
                });
              },
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _weightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Weight (kg) - optional',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.scale),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final weight = double.tryParse(v.trim());
                if (weight == null) return 'Invalid number';
                if (weight <= 0) return 'Weight must be greater than 0';
                if (weight < 0.1 || weight > 100.0) {
                  return 'Dog weight must be between 0.1 and 100 kg';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Age (years) - optional',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.cake),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final age = int.tryParse(v.trim());
                if (age == null) return 'Invalid integer';
                if (age < 0) return 'Age cannot be negative';
                if (age > 25) {
                  return 'Dog age must be between 0 and 25 years';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _telemetryDogIdController,
              decoration: const InputDecoration(
                labelText: 'Bracelet / Device ID - optional',
                hintText: 'Ex: DOG_21',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.watch),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _save,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.pet != null ? 'Update' : 'Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
