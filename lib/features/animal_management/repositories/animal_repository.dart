import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';

class AnimalRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final String _collection = 'animals';

  // CREATE
  Future<String> addAnimal(Animal animal) async {
    final docRef = _firestore.collection(_collection).doc();

    final newAnimal = Animal(
      id: docRef.id,
      name: animal.name,
      identificationNumber: animal.identificationNumber,
      species: animal.species,
      breed: animal.breed,
      sex: animal.sex,
      birthDate: animal.birthDate,
      weight: animal.weight,
      color: animal.color,
      status: animal.status,
      createdAt: animal.createdAt,
      updatedAt: animal.updatedAt,
    );

    await docRef.set(newAnimal.toMap());

    return docRef.id;
  }

  // READ ALL
  Future<List<Animal>> getAnimals() async {
    final snapshot = await _firestore.collection(_collection).get();

    return snapshot.docs.map((doc) {
      return Animal.fromMap(doc.data());
    }).toList();
  }

  // READ ONE
  Future<Animal?> getAnimalById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return Animal.fromMap(doc.data()!);
  }

  // UPDATE
  Future<void> updateAnimal(Animal animal) async {
    final updatedAnimal = Animal(
      id: animal.id,
      name: animal.name,
      identificationNumber: animal.identificationNumber,
      species: animal.species,
      breed: animal.breed,
      sex: animal.sex,
      birthDate: animal.birthDate,
      weight: animal.weight,
      color: animal.color,
      status: animal.status,
      createdAt: animal.createdAt,
      updatedAt: DateTime.now(),
    );

    await _firestore
        .collection(_collection)
        .doc(animal.id)
        .update(updatedAnimal.toMap());
  }

  // DELETE
  Future<void> deleteAnimal(String id) async {
    await _firestore.collection(_collection).doc(id).delete();
  }
}
