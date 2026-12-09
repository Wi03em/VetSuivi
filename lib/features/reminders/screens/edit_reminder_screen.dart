import 'package:material_ui/material_ui.dart';

import '../../../core/services/notification_service.dart';
import '../models/reminder.dart';
import '../repositories/reminder_repository.dart';

class EditReminderScreen extends StatefulWidget {
  final Reminder reminder;

  const EditReminderScreen({super.key, required this.reminder});

  @override
  State<EditReminderScreen> createState() => _EditReminderScreenState();
}

class _EditReminderScreenState extends State<EditReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = ReminderRepository();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late ReminderType _selectedType;
  late DateTime _dueDate;
  late bool _notificationEnabled;
  DateTime? _notificationDateTime;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final reminder = widget.reminder;

    _titleController = TextEditingController(text: reminder.title);
    _descriptionController = TextEditingController(text: reminder.description);

    _selectedType = reminder.type;
    _dueDate = reminder.dueDate;
    _notificationEnabled = reminder.notificationEnabled;
    _notificationDateTime = reminder.notificationDateTime;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // Sélection de la date du rappel.
  Future<void> _selectDueDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selectedDate == null || !mounted) return;

    setState(() {
      _dueDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        _dueDate.hour,
        _dueDate.minute,
      );
    });
  }

  // Sélection de l'heure du rappel.
  Future<void> _selectDueTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
      helpText: 'Choisir l’heure du rappel',
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _dueDate = DateTime(
        _dueDate.year,
        _dueDate.month,
        _dueDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  // Sélection de la date et de l'heure de notification.
  Future<void> _selectNotificationDateTime() async {
    final now = DateTime.now();

    final current =
        _notificationDateTime ?? now.add(const Duration(minutes: 5));

    final initialDate = current.isBefore(now) ? now : current;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2100),
    );

    if (selectedDate == null || !mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: 'Choisir l’heure de notification',
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _notificationDateTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  bool _validateNotification() {
    if (!_notificationEnabled) return true;

    if (_notificationDateTime == null) {
      _showMessage('Veuillez choisir la date et l’heure de notification.');
      return false;
    }

    if (!_notificationDateTime!.isAfter(DateTime.now())) {
      _showMessage('La notification doit être programmée dans le futur.');
      return false;
    }

    final notificationDay = DateTime(
      _notificationDateTime!.year,
      _notificationDateTime!.month,
      _notificationDateTime!.day,
    );

    final dueDay = DateTime(_dueDate.year, _dueDate.month, _dueDate.day);

    if (notificationDay.isAfter(dueDay)) {
      _showMessage(
        'La notification doit être programmée au plus tard le jour du rappel.',
      );
      return false;
    }

    return true;
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_validateNotification()) return;

    setState(() {
      _isSaving = true;
    });

    final updatedReminder = Reminder(
      id: widget.reminder.id,
      animalId: widget.reminder.animalId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      type: _selectedType,
      status: widget.reminder.status,
      dueDate: _dueDate,
      createdAt: widget.reminder.createdAt,
      notificationEnabled: _notificationEnabled,
      notificationDateTime: _notificationEnabled ? _notificationDateTime : null,
    );

    try {
      await _repository.updateReminder(updatedReminder);

      await NotificationService.instance.scheduleReminder(updatedReminder);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rappel modifié avec succès.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      await _showMessage(
        'Une erreur est survenue pendant la modification :\n\n$error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showMessage(String message) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Information'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF168C80);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le rappel'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informations du rappel',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Titre du rappel',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir un titre.';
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
                  prefixIcon: Icon(Icons.description_outlined),
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<ReminderType>(
                initialValue: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Type de rappel',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                items: ReminderType.values.map((type) {
                  return DropdownMenuItem<ReminderType>(
                    value: type,
                    child: Text(_typeLabel(type)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedType = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 24),

              const Text(
                'Date et heure du rappel',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 10),

              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.calendar_month,
                        color: primaryColor,
                      ),
                      title: const Text('Date prévue'),
                      subtitle: Text(_formatDate(_dueDate)),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: _selectDueDate,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.access_time,
                        color: primaryColor,
                      ),
                      title: const Text('Heure prévue'),
                      subtitle: Text(_formatTime(_dueDate)),
                      trailing: const Icon(Icons.edit),
                      onTap: _selectDueTime,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Notification',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activer la notification'),
                subtitle: const Text(
                  'Recevoir une notification avant la date du rappel.',
                ),
                value: _notificationEnabled,
                activeThumbColor: primaryColor,
                onChanged: (value) {
                  setState(() {
                    _notificationEnabled = value;

                    if (!value) {
                      _notificationDateTime = null;
                    } else {
                      _notificationDateTime ??= DateTime.now().add(
                        const Duration(minutes: 5),
                      );
                    }
                  });
                },
              ),

              if (_notificationEnabled) ...[
                const SizedBox(height: 8),

                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.notifications_active_outlined,
                      color: primaryColor,
                    ),
                    title: const Text('Date et heure de notification'),
                    subtitle: Text(
                      _notificationDateTime == null
                          ? 'Aucune date sélectionnée'
                          : '${_formatDate(_notificationDateTime!)} à '
                                '${_formatTime(_notificationDateTime!)}',
                    ),
                    trailing: const Icon(Icons.edit),
                    onTap: _selectNotificationDateTime,
                  ),
                ),
              ],

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveChanges,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isSaving
                        ? 'Enregistrement...'
                        : 'Enregistrer les modifications',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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
