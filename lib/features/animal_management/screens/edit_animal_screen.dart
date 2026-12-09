import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';
import '../services/animal_image_service.dart';

class EditAnimalScreen extends StatefulWidget {
  final Animal animal;

  const EditAnimalScreen({super.key, required this.animal});

  @override
  State<EditAnimalScreen> createState() => _EditAnimalScreenState();
}

class _EditAnimalScreenState extends State<EditAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  final AnimalRepository _repository = AnimalRepository();
  final AnimalImageService _imageService = AnimalImageService();

  late final TextEditingController _nameController;
  late final TextEditingController _idController;
  late final TextEditingController _breedController;
  late final TextEditingController _weightController;
  late final TextEditingController _colorController;

  late AnimalSpecies _selectedSpecies;
  late AnimalSex _selectedSex;
  late AnimalStatus _selectedStatus;
  late DateTime? _birthDate;

  XFile? _selectedImage;
  bool _removeImage = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final animal = widget.animal;

    _nameController = TextEditingController(text: animal.name ?? '');
    _idController = TextEditingController(
      text: animal.identificationNumber ?? '',
    );
    _breedController = TextEditingController(text: animal.breed ?? '');
    _weightController = TextEditingController(
      text: animal.weight?.toString() ?? '',
    );
    _colorController = TextEditingController(text: animal.color ?? '');

    _selectedSpecies = animal.species;
    _selectedSex = animal.sex;
    _selectedStatus = animal.status;
    _birthDate = animal.birthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = source == ImageSource.camera
          ? await _imageService.pickFromCamera()
          : await _imageService.pickFromGallery();

      if (image != null && mounted) {
        setState(() {
          _selectedImage = image;
          _removeImage = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de sélectionner la photo : $e')),
      );
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Photo de l’animal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choisir depuis la galerie'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Prendre une photo'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
              if (_selectedImage != null ||
                  (!_removeImage &&
                      widget.animal.imageUrl != null &&
                      widget.animal.imageUrl!.isNotEmpty))
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    'Supprimer la photo',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    setState(() {
                      _selectedImage = null;
                      _removeImage = true;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImagePreview() {
    Widget image;

    if (_selectedImage != null) {
      image = Image.file(
        File(_selectedImage!.path),
        width: 160,
        height: 160,
        fit: BoxFit.cover,
      );
    } else if (!_removeImage &&
        widget.animal.imageUrl != null &&
        widget.animal.imageUrl!.isNotEmpty) {
      image = Image.network(
        widget.animal.imageUrl!,
        width: 160,
        height: 160,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(Icons.pets, size: 65, color: Colors.teal);
        },
      );
    } else {
      image = const Icon(Icons.add_a_photo, size: 65, color: Colors.teal);
    }

    return Column(
      children: [
        const Text(
          'Photo de l’animal',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 160,
            height: 160,
            color: Colors.teal.shade50,
            child: image,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _showImageOptions,
          icon: const Icon(Icons.edit),
          label: Text(
            _selectedImage != null ||
                    (!_removeImage &&
                        widget.animal.imageUrl != null &&
                        widget.animal.imageUrl!.isNotEmpty)
                ? 'Changer la photo'
                : 'Ajouter une photo',
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (selectedDate != null) {
      setState(() {
        _birthDate = selectedDate;
      });
    }
  }

  Future<void> _saveAnimal() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      String? imageUrl = widget.animal.imageUrl;

      if (_removeImage) {
        imageUrl = null;
      }

      if (_selectedImage != null) {
        imageUrl = await _imageService.uploadImage(_selectedImage!);
      }

      final now = DateTime.now();
      final weightText = _weightController.text.trim().replaceAll(',', '.');

      final updatedAnimal = Animal(
        id: widget.animal.id,
        name: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        identificationNumber: _idController.text.trim().isEmpty
            ? null
            : _idController.text.trim(),
        species: _selectedSpecies,
        breed: _breedController.text.trim().isEmpty
            ? null
            : _breedController.text.trim(),
        sex: _selectedSex,
        birthDate: _birthDate,
        weight: weightText.isEmpty ? null : double.parse(weightText),
        color: _colorController.text.trim().isEmpty
            ? null
            : _colorController.text.trim(),
        status: _selectedStatus,
        isArchived: widget.animal.isArchived,
        createdAt: widget.animal.createdAt,
        updatedAt: now,
        imageUrl: imageUrl,
      );

      await _repository.updateAnimal(updatedAnimal);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal modifié avec succès.')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la modification : $e')),
      );

      setState(() {
        _isSaving = false;
      });
    }
  }

  String _speciesLabel(AnimalSpecies species) {
    return species.name[0].toUpperCase() + species.name.substring(1);
  }

  String _sexLabel(AnimalSex sex) {
    switch (sex) {
      case AnimalSex.male:
        return 'Mâle';
      case AnimalSex.female:
        return 'Femelle';
      case AnimalSex.unknown:
        return 'Inconnu';
    }
  }

  String _statusLabel(AnimalStatus status) {
    switch (status) {
      case AnimalStatus.active:
        return 'Actif';
      case AnimalStatus.deceased:
        return 'Décédé';
      case AnimalStatus.sold:
        return 'Vendu';
      case AnimalStatus.transferred:
        return 'Transféré';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier un animal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildImagePreview(),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom de l’animal',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _idController,
                decoration: const InputDecoration(
                  labelText: 'Numéro d’identification',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<AnimalSpecies>(
                initialValue: _selectedSpecies,
                decoration: const InputDecoration(
                  labelText: 'Espèce',
                  border: OutlineInputBorder(),
                ),
                items: AnimalSpecies.values.map((species) {
                  return DropdownMenuItem(
                    value: species,
                    child: Text(_speciesLabel(species)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedSpecies = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _breedController,
                decoration: const InputDecoration(
                  labelText: 'Race',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<AnimalSex>(
                initialValue: _selectedSex,
                decoration: const InputDecoration(
                  labelText: 'Sexe',
                  border: OutlineInputBorder(),
                ),
                items: AnimalSex.values.map((sex) {
                  return DropdownMenuItem(
                    value: sex,
                    child: Text(_sexLabel(sex)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedSex = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date de naissance'),
                subtitle: Text(
                  _birthDate == null
                      ? 'Non renseignée'
                      : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.calendar_month),
                  onPressed: _selectBirthDate,
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Poids (kg)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return null;
                  }

                  final weight = double.tryParse(
                    value.trim().replaceAll(',', '.'),
                  );

                  if (weight == null || weight <= 0) {
                    return 'Entrez un poids valide supérieur à zéro.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _colorController,
                decoration: const InputDecoration(
                  labelText: 'Couleur',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<AnimalStatus>(
                initialValue: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Statut de l’animal',
                  border: OutlineInputBorder(),
                ),
                items: AnimalStatus.values.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(_statusLabel(status)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _isSaving ? null : _saveAnimal,
                child: _isSaving
                    ? const CircularProgressIndicator()
                    : const Text('Enregistrer les modifications'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
