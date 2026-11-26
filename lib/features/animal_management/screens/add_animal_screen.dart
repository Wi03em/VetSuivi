import 'package:material_ui/material_ui.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key});

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = AnimalRepository();

  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _breedController = TextEditingController();
  final _weightController = TextEditingController();
  final _colorController = TextEditingController();

  AnimalSpecies _species = AnimalSpecies.chien;
  AnimalSex _sex = AnimalSex.unknown;
  DateTime? _birthDate;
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

  Future<void> _selectBirthDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (selected != null) {
      setState(() => _birthDate = selected);
    }
  }

  Future<void> _saveAnimal() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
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
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error saving animal: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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

              _field(_nameController, 'Animal Name', requiredField: false),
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
                onChanged: (value) {
                  if (value != null) setState(() => _species = value);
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
                onChanged: (value) {
                  if (value != null) setState(() => _sex = value);
                },
              ),

              const SizedBox(height: 16),

              InkWell(
                onTap: _selectBirthDate,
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
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'Saving...' : 'Save Animal'),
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
