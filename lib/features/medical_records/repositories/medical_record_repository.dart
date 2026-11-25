import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/medical_record.dart';

class MedicalRecordRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // CREATE
  Future<void> addMedicalRecord(MedicalRecord record) async {
    await _firestore.collection('medical_records').add(record.toMap());
  }

  // READ
  Future<List<MedicalRecord>> getMedicalRecords(String animalId) async {
    final snapshot = await _firestore
        .collection('medical_records')
        .where('animalId', isEqualTo: animalId)
        .get();

    return snapshot.docs.map((doc) {
      return MedicalRecord.fromMap(doc.id, doc.data());
    }).toList();
  }

  // UPDATE
  Future<void> updateMedicalRecord(MedicalRecord record) async {
    await _firestore
        .collection('medical_records')
        .doc(record.id)
        .update(record.toMap());
  }

  // DELETE
  Future<void> deleteMedicalRecord(String recordId) async {
    await _firestore.collection('medical_records').doc(recordId).delete();
  }
}
