import 'package:cloud_firestore/cloud_firestore.dart';

class MedicalRecord {
  final String id;
  final String animalId;
  final DateTime consultationDate;
  final String symptoms;
  final String diagnosis;
  final String treatment;
  final String notes;

  MedicalRecord({
    required this.id,
    required this.animalId,
    required this.consultationDate,
    required this.symptoms,
    required this.diagnosis,
    required this.treatment,
    required this.notes,
  });

  // Convert the medical record into a Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'animalId': animalId,
      'consultationDate': consultationDate,
      'symptoms': symptoms,
      'diagnosis': diagnosis,
      'treatment': treatment,
      'notes': notes,
    };
  }

  // Create a medical record from a Firestore document
  factory MedicalRecord.fromMap(String id, Map<String, dynamic> map) {
    return MedicalRecord(
      id: id,
      animalId: map['animalId'] ?? '',
      consultationDate: (map['consultationDate'] as Timestamp).toDate(),
      symptoms: map['symptoms'] ?? '',
      diagnosis: map['diagnosis'] ?? '',
      treatment: map['treatment'] ?? '',
      notes: map['notes'] ?? '',
    );
  }
}
