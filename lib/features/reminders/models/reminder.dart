import 'package:cloud_firestore/cloud_firestore.dart';

enum ReminderType { vaccination, treatment, appointment }

enum ReminderStatus { pending, completed, cancelled }

class Reminder {
  final String id;
  final String animalId;
  final String title;
  final String description;
  final ReminderType type;
  final ReminderStatus status;
  final DateTime dueDate;
  final DateTime createdAt;

  // Configuration de la notification
  final bool notificationEnabled;
  final DateTime? notificationDateTime;

  const Reminder({
    required this.id,
    required this.animalId,
    required this.title,
    this.description = '',
    required this.type,
    this.status = ReminderStatus.pending,
    required this.dueDate,
    required this.createdAt,
    this.notificationEnabled = false,
    this.notificationDateTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'animalId': animalId,
      'title': title,
      'description': description,
      'type': type.name,
      'status': status.name,
      'dueDate': Timestamp.fromDate(dueDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'notificationEnabled': notificationEnabled,
      'notificationDateTime': notificationDateTime == null
          ? null
          : Timestamp.fromDate(notificationDateTime!),
    };
  }

  factory Reminder.fromMap(String id, Map<String, dynamic> map) {
    return Reminder(
      id: id,
      animalId: map['animalId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      type: ReminderType.values.firstWhere(
        (value) => value.name == map['type'],
        orElse: () => ReminderType.vaccination,
      ),
      status: ReminderStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => ReminderStatus.pending,
      ),
      dueDate: (map['dueDate'] as Timestamp).toDate(),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      notificationEnabled: map['notificationEnabled'] as bool? ?? false,
      notificationDateTime: (map['notificationDateTime'] as Timestamp?)
          ?.toDate(),
    );
  }

  Reminder copyWith({
    String? title,
    String? description,
    ReminderStatus? status,
    DateTime? dueDate,
    bool? notificationEnabled,
    DateTime? notificationDateTime,
  }) {
    return Reminder(
      id: id,
      animalId: animalId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      notificationDateTime: notificationDateTime ?? this.notificationDateTime,
    );
  }
}
