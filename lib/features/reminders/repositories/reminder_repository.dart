import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reminder.dart';

class ReminderRepository {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('reminders');

  // Ajouter un rappel
  Future<void> addReminder(Reminder reminder) async {
    await _collection.doc(reminder.id).set(reminder.toMap());
  }

  // Récupérer les rappels en temps réel
  Stream<List<Reminder>> getReminders() {
    return _collection.orderBy('dueDate').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Reminder.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  // Récupérer les rappels d'un animal
  Stream<List<Reminder>> getRemindersByAnimal(String animalId) {
    return _collection
        .where('animalId', isEqualTo: animalId)
        .orderBy('dueDate')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Reminder.fromMap(doc.id, doc.data());
          }).toList();
        });
  }

  // Modifier le statut d'un rappel
  Future<void> updateReminderStatus(
    String reminderId,
    ReminderStatus status,
  ) async {
    await _collection.doc(reminderId).update({'status': status.name});
  }

  // Modifier un rappel
  Future<void> updateReminder(Reminder reminder) async {
    await _collection.doc(reminder.id).update(reminder.toMap());
  }

  // Supprimer un rappel
  Future<void> deleteReminder(String reminderId) async {
    await _collection.doc(reminderId).delete();
  }
}
