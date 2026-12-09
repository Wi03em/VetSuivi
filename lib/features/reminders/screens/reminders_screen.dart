import 'package:material_ui/material_ui.dart';

import '../../animal_management/models/animal.dart';
import '../../animal_management/repositories/animal_repository.dart';

import '../models/reminder.dart';
import '../repositories/reminder_repository.dart';

import 'add_reminder_screen.dart';
import 'edit_reminder_screen.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = ReminderRepository();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Rappels',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: StreamBuilder<List<Reminder>>(
        stream: repository.getReminders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Erreur lors du chargement des rappels.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final reminders = snapshot.data ?? [];

          if (reminders.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reminders.length,
            itemBuilder: (context, index) {
              final reminder = reminders[index];

              return _buildReminderCard(context, reminder, repository);
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddReminderScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  // État vide
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none,
              size: 64,
              color: Colors.grey.shade400,
            ),

            const SizedBox(height: 16),

            const Text(
              'Aucun rappel pour le moment',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              'Ajoutez un rappel de vaccination, '
              'de traitement ou de rendez-vous.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  // Carte d'un rappel
  Widget _buildReminderCard(
    BuildContext context,
    Reminder reminder,
    ReminderRepository repository,
  ) {
    final isCompleted = reminder.status == ReminderStatus.completed;

    final isCancelled = reminder.status == ReminderStatus.cancelled;

    final isOverdue =
        reminder.dueDate.isBefore(DateTime.now()) &&
        !isCompleted &&
        !isCancelled;

    return FutureBuilder<Animal?>(
      future: AnimalRepository().getAnimalById(reminder.animalId),

      builder: (context, animalSnapshot) {
        final animal = animalSnapshot.data;

        String animalName = 'Animal inconnu';
        String? imageUrl;

        if (animalSnapshot.connectionState == ConnectionState.waiting) {
          animalName = 'Chargement...';
        } else if (animal != null) {
          final name = animal.name?.trim() ?? '';
          final identification = animal.identificationNumber ?? '';

          animalName = name.isNotEmpty
              ? name
              : identification.isNotEmpty
              ? identification
              : 'Animal sans nom';

          imageUrl = animal.imageUrl;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),

          child: Padding(
            padding: const EdgeInsets.all(8),

            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Photo de l'animal
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: imageUrl != null && imageUrl.trim().isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _animalPlaceholder();
                            },
                          )
                        : _animalPlaceholder(),
                  ),
                ),

                const SizedBox(width: 12),

                // Informations du rappel
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        _getTypeLabel(reminder.type),
                        style: TextStyle(color: Colors.grey.shade700),
                      ),

                      Text('Date : ${_formatDate(reminder.dueDate)}'),

                      const SizedBox(height: 5),

                      Row(
                        children: [
                          Icon(
                            Icons.pets,
                            size: 16,
                            color: Colors.grey.shade700,
                          ),

                          const SizedBox(width: 5),

                          Expanded(
                            child: Text(
                              animalName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'Statut : ${_getStatusLabel(reminder.status, isOverdue)}',
                        style: TextStyle(
                          color: isOverdue ? Colors.red : Colors.grey.shade700,
                          fontWeight: isOverdue
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 4),

                // Actions verticales
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Modifier
                    IconButton(
                      tooltip: 'Modifier le rappel',
                      icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EditReminderScreen(reminder: reminder),
                          ),
                        );
                      },
                    ),

                    // Supprimer
                    IconButton(
                      tooltip: 'Supprimer le rappel',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () {
                        _confirmDelete(context, reminder, repository);
                      },
                    ),

                    // Terminer ou désélectionner
                    if (!isCancelled)
                      IconButton(
                        tooltip: isCompleted
                            ? 'Annuler le statut terminé'
                            : 'Marquer comme terminé',
                        icon: Icon(
                          isCompleted
                              ? Icons.check_circle
                              : Icons.check_circle_outline,
                          color: Colors.green,
                        ),
                        onPressed: () async {
                          // Confirmation de désélection
                          if (isCompleted) {
                            final confirmed = await _confirmUncomplete(context);

                            if (confirmed != true) return;
                          }

                          try {
                            await repository.updateReminderStatus(
                              reminder.id,
                              isCompleted
                                  ? ReminderStatus.pending
                                  : ReminderStatus.completed,
                            );

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isCompleted
                                      ? 'Le rappel est de nouveau en attente.'
                                      : 'Le rappel est marqué comme terminé.',
                                ),
                              ),
                            );
                          } catch (error) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Impossible de modifier le statut du rappel.',
                                ),
                              ),
                            );
                          }
                        },
                      )
                    else
                      const Icon(Icons.cancel, color: Colors.grey),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Image par défaut
  Widget _animalPlaceholder() {
    return Container(
      color: Colors.grey.shade200,
      child: Icon(Icons.pets, size: 36, color: Colors.grey.shade500),
    );
  }

  // Confirmation avant désélection
  Future<bool?> _confirmUncomplete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Annuler le statut terminé ?'),

          content: const Text(
            'Voulez-vous vraiment remettre ce rappel '
            'en attente ?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Non'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Oui, désélectionner',
                style: TextStyle(color: Colors.green),
              ),
            ),
          ],
        );
      },
    );
  }

  // Confirmation avant suppression
  Future<void> _confirmDelete(
    BuildContext context,
    Reminder reminder,
    ReminderRepository repository,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Supprimer le rappel'),

          content: Text(
            'Voulez-vous vraiment supprimer '
            '"${reminder.title}" ?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Annuler'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await repository.deleteReminder(reminder.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rappel supprimé avec succès.')),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de supprimer le rappel.')),
      );
    }
  }

  // Nom du type
  String _getTypeLabel(ReminderType type) {
    switch (type) {
      case ReminderType.vaccination:
        return 'Vaccination';

      case ReminderType.treatment:
        return 'Traitement';

      case ReminderType.appointment:
        return 'Rendez-vous';
    }
  }

  // Nom du statut
  String _getStatusLabel(ReminderStatus status, bool isOverdue) {
    if (isOverdue) return 'En retard';

    switch (status) {
      case ReminderStatus.pending:
        return 'En attente';

      case ReminderStatus.completed:
        return 'Terminé';

      case ReminderStatus.cancelled:
        return 'Annulé';
    }
  }

  // Format de la date
  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
