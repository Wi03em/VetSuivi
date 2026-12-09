import 'package:material_ui/material_ui.dart';

import '../services/consultation_ai_service.dart';
import '../services/speech_to_text_service.dart';
import '../models/medical_record.dart';
import '../repositories/medical_record_repository.dart';

class AddMedicalRecordScreen extends StatefulWidget {
  final String animalId;

  const AddMedicalRecordScreen({super.key, required this.animalId});

  @override
  State<AddMedicalRecordScreen> createState() => _AddMedicalRecordScreenState();
}

class _AddMedicalRecordScreenState extends State<AddMedicalRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = MedicalRecordRepository();
  final _speechService = SpeechToTextService();
  final _aiService = ConsultationAiService();

  String _consultationTranscript = '';
  bool _isProcessingAI = false;

  final _symptomsController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _treatmentController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;
  bool _isListening = false;

  @override
  void dispose() {
    _symptomsController.dispose();
    _diagnosisController.dispose();
    _treatmentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _toggleConsultationListening() async {
    if (_isListening) {
      await _speechService.stopListening();

      if (_consultationTranscript.trim().isEmpty) {
        if (mounted) {
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No speech was recognized. Please try again.'),
            ),
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          _isListening = false;
          _isProcessingAI = true;
        });
      }

      try {
        final fields = await _aiService.extractConsultationFields(
          _consultationTranscript,
        );

        if (!mounted) return;

        setState(() {
          _symptomsController.text = fields['symptoms'] ?? '';
          _diagnosisController.text = fields['diagnosis'] ?? '';
          _treatmentController.text = fields['treatment'] ?? '';
          _notesController.text = fields['notes'] ?? '';

          _symptomsController.selection = TextSelection.collapsed(
            offset: _symptomsController.text.length,
          );
          _diagnosisController.selection = TextSelection.collapsed(
            offset: _diagnosisController.text.length,
          );
          _treatmentController.selection = TextSelection.collapsed(
            offset: _treatmentController.text.length,
          );
          _notesController.selection = TextSelection.collapsed(
            offset: _notesController.text.length,
          );

          _isProcessingAI = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Consultation fields organized successfully!'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        setState(() => _isProcessingAI = false);

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('AI processing failed: $e')));
      }

      return;
    }

    _consultationTranscript = '';

    final available = await _speechService.initialize(
      onError: (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Speech recognition error: $error')),
          );
        }
      },
    );

    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition is not available.')),
        );
      }
      return;
    }

    if (!mounted) return;

    setState(() => _isListening = true);

    await _speechService.startListening(
      onResult: (recognizedText) {
        if (!mounted) return;

        setState(() {
          _consultationTranscript = recognizedText;
        });
      },
      onError: (error) {
        if (mounted) {
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Speech recognition error: $error')),
          );
        }
      },
    );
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

  Future<void> _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final record = MedicalRecord(
        id: '',
        animalId: widget.animalId,
        consultationDate: _selectedDate,
        symptoms: _symptomsController.text.trim(),
        diagnosis: _diagnosisController.text.trim(),
        treatment: _treatmentController.text.trim(),
        notes: _notesController.text.trim(),
      );

      await _repository.addMedicalRecord(record);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medical record saved successfully!')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to save record: $e')));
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
      appBar: AppBar(title: const Text('New Consultation')),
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

              // Voice dictation and AI organization
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'Voice Consultation',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Dictate the entire consultation naturally. '
                        'Gemini AI will organize the information '
                        'into the appropriate fields.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isProcessingAI
                              ? null
                              : _toggleConsultationListening,
                          icon: Icon(
                            _isListening ? Icons.stop_circle : Icons.mic,
                            color: _isListening ? Colors.red : null,
                          ),
                          label: Text(
                            _isListening
                                ? 'Stop recording'
                                : 'Start consultation dictation',
                          ),
                        ),
                      ),
                      if (_isListening) ...[
                        const SizedBox(height: 12),
                        const Text('Listening... Speak now.'),
                      ],
                      if (_isProcessingAI) ...[
                        const SizedBox(height: 12),
                        const CircularProgressIndicator(),
                        const SizedBox(height: 8),
                        const Text(
                          'Gemini AI is organizing your consultation...',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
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
                  onPressed: _isSaving ? null : _saveRecord,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isSaving ? 'Saving...' : 'Save Consultation'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
