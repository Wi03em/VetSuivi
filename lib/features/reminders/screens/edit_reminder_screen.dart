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

  // Conservée dans Firestore, mais non affichée dans cette interface.
  late DateTime _dueDate;

  late bool _notificationEnabled;
  DateTime? _notificationDateTime;

  bool _isSaving = false;

  static const Color primaryColor = Color(0xFF168C80);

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

  // --------------------------------------------------
  // FORMATS
  // --------------------------------------------------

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

  String _formatDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} à $hour:$minute';
  }

  // --------------------------------------------------
  // MODIFIER DATE ET HEURE DE NOTIFICATION
  // --------------------------------------------------

  Future<void> _selectNotificationDateTime() async {
    final now = DateTime.now();

    final current =
        _notificationDateTime ?? now.add(const Duration(minutes: 5));

    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(_dueDate.year, _dueDate.month, _dueDate.day);

    if (dueDay.isBefore(today)) {
      _showMessage('La date d’échéance de ce rappel est déjà dépassée.');
      return;
    }

    final initialDate = current.isBefore(today)
        ? today
        : current.isAfter(dueDay)
        ? dueDay
        : current;

    // Choisir la date.
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: dueDay,
      helpText: 'Choisir la date de notification',
    );

    if (selectedDate == null || !mounted) return;

    // Choisir l'heure.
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

  // --------------------------------------------------
  // VALIDATION NOTIFICATION
  // --------------------------------------------------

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
        'La notification doit être programmée au plus tard '
        'le jour de l’échéance.',
      );
      return false;
    }

    return true;
  }

  // --------------------------------------------------
  // ENREGISTRER LES MODIFICATIONS
  // --------------------------------------------------

  Future<void> _saveChanges() async {
    if (_isSaving) return;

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

      // La date d'échéance originale est conservée.
      dueDate: _dueDate,

      createdAt: widget.reminder.createdAt,
      notificationEnabled: _notificationEnabled,
      notificationDateTime: _notificationEnabled ? _notificationDateTime : null,
    );

    try {
      // Mettre à jour Firestore.
      await _repository.updateReminder(updatedReminder);

      // Annuler l'ancienne notification et programmer la nouvelle.
      // Si la notification est désactivée, l'ancienne est annulée.
      await NotificationService.instance.scheduleReminder(updatedReminder);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rappel modifié avec succès.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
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

  // --------------------------------------------------
  // MESSAGE
  // --------------------------------------------------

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

  // --------------------------------------------------
  // INTERFACE
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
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

              // TITRE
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

              // DESCRIPTION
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

              // TYPE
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

              // NOTIFICATION
              const Text(
                'Notification',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 8),

              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: const Text('Activer la notification'),
                subtitle: const Text(
                  'Recevoir une notification avant la date du rappel.',
                  style: TextStyle(fontSize: 12),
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

              // CARTE DATE ET HEURE
              if (_notificationEnabled) ...[
                const SizedBox(height: 12),

                InkWell(
                  onTap: _selectNotificationDateTime,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F5F4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFDCE5E3)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 3,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          color: primaryColor,
                          size: 22,
                        ),

                        const SizedBox(width: 14),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Date et heure de notification',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                _notificationDateTime == null
                                    ? 'Choisir une date et une heure'
                                    : _formatDateTime(_notificationDateTime!),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        const Icon(
                          Icons.edit,
                          color: Color(0xFF424242),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 28),

              // ENREGISTRER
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

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
