import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';
import '../services/animal_image_service.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key});

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = AnimalRepository();
  final _imageService = AnimalImageService();

  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _breedController = TextEditingController();
  final _weightController = TextEditingController();
  final _colorController = TextEditingController();

  AnimalSpecies _species = AnimalSpecies.chien;
  AnimalSex _sex = AnimalSex.unknown;
  DateTime? _birthDate;

  XFile? _selectedImage;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  // Choisir une photo depuis la caméra
  Future<void> _pickFromCamera() async {
    try {
      final image = await _imageService.pickFromCamera();

      if (image != null && mounted) {
        setState(() => _selectedImage = image);
      }
    } catch (e) {
      _showMessage('Camera error: $e');
    }
  }

  // Choisir une photo depuis la galerie
  Future<void> _pickFromGallery() async {
    try {
      final image = await _imageService.pickFromGallery();

      if (image != null && mounted) {
        setState(() => _selectedImage = image);
      }
    } catch (e) {
      _showMessage('Gallery error: $e');
    }
  }

  // Afficher les choix de photo
  Future<void> _showImageOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickFromCamera();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickFromGallery();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectBirthDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (selected != null && mounted) {
      setState(() => _birthDate = selected);
    }
  }

  // Enregistrer l'animal et sa photo
  Future<void> _saveAnimal() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      String? imageUrl;

      // Envoyer la photo vers Cloudinary si une photo est sélectionnée
      if (_selectedImage != null) {
        imageUrl = await _imageService.uploadImage(_selectedImage!);
      }

      final now = DateTime.now();

      final animal = Animal(
        id: 'pending',
        name: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        identificationNumber: _idController.text.trim().isEmpty
            ? null
            : _idController.text.trim(),
        species: _species,
        breed: _breedController.text.trim().isEmpty
            ? null
            : _breedController.text.trim(),
        sex: _sex,
        birthDate: _birthDate,
        weight: _weightController.text.trim().isEmpty
            ? null
            : double.parse(_weightController.text.trim()),
        color: _colorController.text.trim().isEmpty
            ? null
            : _colorController.text.trim(),
        imageUrl: imageUrl,
        createdAt: now,
        updatedAt: now,
      );

      await _repository.addAnimal(animal);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal added successfully!')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Error saving animal: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Animal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Animal Information',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the animal details below.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),

              // Section photo
              const Text(
                'Animal Photo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 65,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: _selectedImage != null
                          ? FileImage(File(_selectedImage!.path))
                          : null,
                      child: _selectedImage == null
                          ? const Icon(Icons.pets, size: 55, color: Colors.grey)
                          : null,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _showImageOptions,
                      icon: const Icon(Icons.add_a_photo),
                      label: const Text('Add Animal Photo'),
                    ),
                    if (_selectedImage != null)
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () {
                                setState(() => _selectedImage = null);
                              },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remove Photo'),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              _field(_nameController, 'Animal Name'),
              _field(_idController, 'Identification Number'),

              DropdownButtonFormField<AnimalSpecies>(
                initialValue: _species,
                decoration: const InputDecoration(
                  labelText: 'Species',
                  border: OutlineInputBorder(),
                ),
                items: AnimalSpecies.values.map((species) {
                  return DropdownMenuItem(
                    value: species,
                    child: Text(species.name),
                  );
                }).toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _species = value);
                        }
                      },
              ),

              const SizedBox(height: 16),
              _field(_breedController, 'Breed'),

              DropdownButtonFormField<AnimalSex>(
                initialValue: _sex,
                decoration: const InputDecoration(
                  labelText: 'Sex',
                  border: OutlineInputBorder(),
                ),
                items: AnimalSex.values.map((sex) {
                  return DropdownMenuItem(value: sex, child: Text(sex.name));
                }).toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _sex = value);
                        }
                      },
              ),

              const SizedBox(height: 16),

              InkWell(
                onTap: _saving ? null : _selectBirthDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Birth Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_month),
                  ),
                  child: Text(
                    _birthDate == null
                        ? 'Select birth date'
                        : _formatDate(_birthDate!),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _field(
                _weightController,
                'Weight (kg)',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;

                  final weight = double.tryParse(value.trim());

                  if (weight == null || weight <= 0) {
                    return 'Enter a valid positive weight';
                  }

                  return null;
                },
              ),

              _field(_colorController, 'Color'),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _saveAnimal,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _saving ? 'Uploading and saving...' : 'Save Animal',
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        enabled: !_saving,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            validator ??
            (value) {
              if (requiredField && (value == null || value.trim().isEmpty)) {
                return '$label is required';
              }
              return null;
            },
      ),
    );
  }
}
