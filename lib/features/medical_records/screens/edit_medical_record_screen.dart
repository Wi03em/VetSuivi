import 'package:material_ui/material_ui.dart';

import '../models/medical_record.dart';
import '../repositories/medical_record_repository.dart';

class EditMedicalRecordScreen extends StatefulWidget {
  final MedicalRecord record;

  const EditMedicalRecordScreen({super.key, required this.record});

  @override
  State<EditMedicalRecordScreen> createState() =>
      _EditMedicalRecordScreenState();
}

class _EditMedicalRecordScreenState extends State<EditMedicalRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = MedicalRecordRepository();

  late TextEditingController _symptomsController;
  late TextEditingController _diagnosisController;
  late TextEditingController _treatmentController;
  late TextEditingController _notesController;

  late DateTime _selectedDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _symptomsController = TextEditingController(text: widget.record.symptoms);
    _diagnosisController = TextEditingController(text: widget.record.diagnosis);
    _treatmentController = TextEditingController(text: widget.record.treatment);
    _notesController = TextEditingController(text: widget.record.notes);

    _selectedDate = widget.record.consultationDate;
  }

  @override
  void dispose() {
    _symptomsController.dispose();
    _diagnosisController.dispose();
    _treatmentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  Future<void> _updateRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedRecord = MedicalRecord(
        id: widget.record.id,
        animalId: widget.record.animalId,
        consultationDate: _selectedDate,
        symptoms: _symptomsController.text.trim(),
        diagnosis: _diagnosisController.text.trim(),
        treatment: _treatmentController.text.trim(),
        notes: _notesController.text.trim(),
      );

      await _repository.updateMedicalRecord(updatedRecord);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Consultation updated successfully!')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Update failed: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
    bool requiredField = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
        validator: requiredField
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Consultation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: const Text('Consultation date'),
                  subtitle: Text(
                    '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                  ),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(height: 20),

              _buildField(
                label: 'Symptoms',
                controller: _symptomsController,
                maxLines: 3,
                requiredField: true,
              ),

              _buildField(
                label: 'Diagnosis',
                controller: _diagnosisController,
                maxLines: 2,
                requiredField: true,
              ),

              _buildField(
                label: 'Treatment',
                controller: _treatmentController,
                maxLines: 3,
                requiredField: true,
              ),

              _buildField(
                label: 'Additional notes',
                controller: _notesController,
                maxLines: 4,
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _updateRecord,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _isSaving ? 'Updating...' : 'Update Consultation',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
