import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../animal_management/models/animal.dart';
import '../../animal_management/repositories/animal_repository.dart';
import '../../../core/services/notification_service.dart';
import '../models/reminder.dart';
import '../repositories/reminder_repository.dart';

class AddReminderScreen extends StatefulWidget {
  const AddReminderScreen({super.key});

  @override
  State<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends State<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final _animalRepository = AnimalRepository();
  final _reminderRepository = ReminderRepository();

  late final Future<List<Animal>> _animalsFuture;

  String? _selectedAnimalId;
  ReminderType _selectedType = ReminderType.vaccination;

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  bool _notificationEnabled = false;
  DateTime? _notificationDateTime;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _animalsFuture = _animalRepository.getAnimals();

    _notificationDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      9,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _animalLabel(Animal animal) {
    final name = animal.name?.trim() ?? '';
    final identification = animal.identificationNumber ?? 'Sans numéro';

    if (name.isNotEmpty) {
      return '$name ($identification)';
    }

    return identification;
  }

  String _typeLabel(ReminderType type) {
    switch (type) {
      case ReminderType.vaccination:
        return 'Vaccination';
      case ReminderType.treatment:
        return 'Traitement';
      case ReminderType.appointment:
        return 'Rendez-vous';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> _selectDate() async {
    final today = _dateOnly(DateTime.now());

    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: DateTime(2100),
    );

    if (date == null) return;

    setState(() {
      _selectedDate = _dateOnly(date);

      if (_notificationDateTime != null &&
          _dateOnly(_notificationDateTime!).isAfter(_selectedDate)) {
        _notificationDateTime = DateTime(date.year, date.month, date.day, 9);
      }
    });
  }

  Future<void> _selectNotificationDate() async {
    final today = _dateOnly(DateTime.now());

    if (_selectedDate.isBefore(today)) {
      _showMessage('La date du rappel doit être aujourd’hui ou dans le futur.');
      return;
    }

    final currentDate = _dateOnly(_notificationDateTime!);

    final initialDate = currentDate.isBefore(today)
        ? today
        : currentDate.isAfter(_selectedDate)
        ? _selectedDate
        : currentDate;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: _selectedDate,
    );

    if (date == null) return;

    setState(() {
      _notificationDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        _notificationDateTime!.hour,
        _notificationDateTime!.minute,
      );
    });
  }

  Future<void> _selectNotificationTime() async {
    final currentTime = _notificationDateTime!;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentTime),
    );

    if (time == null) return;

    setState(() {
      _notificationDateTime = DateTime(
        currentTime.year,
        currentTime.month,
        currentTime.day,
        time.hour,
        time.minute,
      );
    });
  }

  bool _isNotificationDateValid(DateTime notificationDate) {
    final now = DateTime.now();

    if (!notificationDate.isAfter(now)) {
      return false;
    }

    if (_dateOnly(notificationDate).isAfter(_dateOnly(_selectedDate))) {
      return false;
    }

    if (_dateOnly(notificationDate).isBefore(_dateOnly(now))) {
      return false;
    }

    return true;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveReminder() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedAnimalId == null) {
      _showMessage('Veuillez sélectionner un animal.');
      return;
    }

    if (_notificationEnabled) {
      if (_notificationDateTime == null ||
          !_isNotificationDateValid(_notificationDateTime!)) {
        _showMessage(
          'La date et l’heure de notification doivent être '
          'dans le futur et ne pas dépasser la date d’échéance.',
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final reminderId = FirebaseFirestore.instance
          .collection('reminders')
          .doc()
          .id;

      final reminder = Reminder(
        id: reminderId,
        animalId: _selectedAnimalId!,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        type: _selectedType,
        status: ReminderStatus.pending,
        dueDate: _selectedDate,
        createdAt: DateTime.now(),
        notificationEnabled: _notificationEnabled,
        notificationDateTime: _notificationEnabled
            ? _notificationDateTime
            : null,
      );

      // 1. Enregistrer le rappel dans Firestore.
      await _reminderRepository.addReminder(reminder);

      // 2. Programmer la notification si elle est activée.
      String? notificationError;

      if (reminder.notificationEnabled) {
        try {
          await NotificationService.instance.scheduleReminder(reminder);
        } catch (error) {
          notificationError = error.toString();
        }
      }

      if (!mounted) return;

      if (notificationError != null) {
        // Le rappel existe dans Firestore, mais la notification
        // n'a pas pu être programmée.
        await showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Rappel enregistré'),
              content: Text(
                'Le rappel a été enregistré avec succès, '
                'mais la notification n’a pas pu être programmée.\n\n'
                'Détail : $notificationError',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Compris'),
                ),
              ],
            );
          },
        );

        if (!mounted) return;

        Navigator.pop(context, true);
        return;
      }

      _showMessage('Rappel ajouté avec succès.');

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Erreur lors de l’ajout : $error');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildNotificationSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Activer une notification',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Recevoir une alerte avant ou le jour du rappel.',
              ),
              secondary: const Icon(Icons.notifications_active_outlined),
              value: _notificationEnabled,
              onChanged: (value) {
                setState(() {
                  _notificationEnabled = value;
                });
              },
            ),

            if (_notificationEnabled) ...[
              const Divider(),
              const SizedBox(height: 12),

              const Text(
                'Date de notification',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _selectNotificationDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(_formatDate(_notificationDateTime!)),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Heure de notification',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _selectNotificationTime,
                  icon: const Icon(Icons.access_time),
                  label: Text(_formatTime(_notificationDateTime!)),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Choisissez une date et une heure dans le futur, '
                'au plus tard le jour de l’échéance.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un rappel')),
      body: FutureBuilder<List<Animal>>(
        future: _animalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les animaux.'),
            );
          }

          final animalMap = <String, Animal>{
            for (final animal in snapshot.data ?? []) animal.id: animal,
          };

          final animals = animalMap.values.toList();

          if (animals.isEmpty) {
            return const Center(child: Text('Aucun animal disponible.'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Informations du rappel',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 20),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedAnimalId,
                    decoration: const InputDecoration(
                      labelText: 'Animal',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.pets),
                    ),
                    items: animals.map((animal) {
                      return DropdownMenuItem<String>(
                        value: animal.id,
                        child: Text(_animalLabel(animal)),
                      );
                    }).toList(),
                    onChanged: (animalId) {
                      setState(() {
                        _selectedAnimalId = animalId;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Veuillez sélectionner un animal.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<ReminderType>(
                    initialValue: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Type de rappel',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: ReminderType.values.map((type) {
                      return DropdownMenuItem<ReminderType>(
                        value: type,
                        child: Text(_typeLabel(type)),
                      );
                    }).toList(),
                    onChanged: (type) {
                      if (type != null) {
                        setState(() {
                          _selectedType = type;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Titre du rappel',
                      hintText: 'Exemple : Vaccin contre la rage',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.edit_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Le titre est obligatoire.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description (facultative)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Date d’échéance',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed: _selectDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_formatDate(_selectedDate)),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Notification personnalisée',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  _buildNotificationSection(),

                  const SizedBox(height: 28),

                  FilledButton.icon(
                    onPressed: _isLoading ? null : _saveReminder,
                    icon: const Icon(Icons.save),
                    label: Text(
                      _isLoading
                          ? 'Enregistrement...'
                          : 'Enregistrer le rappel',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
