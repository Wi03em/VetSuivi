import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';

class AnimalRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final String _collection = 'animals';

  CollectionReference<Map<String, dynamic>> get _animals =>
      _firestore.collection(_collection);

  // CREATE
  Future<String> addAnimal(Animal animal) async {
    final docRef = _animals.doc();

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
      isArchived: false,
      createdAt: animal.createdAt,
      updatedAt: animal.updatedAt,
      imageUrl: animal.imageUrl,
    );

    await docRef.set(newAnimal.toMap());

    return docRef.id;
  }

  // READ ACTIVE ANIMALS
  Future<List<Animal>> getAnimals() async {
    final snapshot = await _animals.get();

    return snapshot.docs
        .map((doc) => Animal.fromMap({...doc.data(), 'id': doc.id}))
        .where((animal) => !animal.isArchived)
        .toList();
  }

  // READ ARCHIVED ANIMALS
  Future<List<Animal>> getArchivedAnimals() async {
    final snapshot = await _animals.get();

    return snapshot.docs
        .map((doc) => Animal.fromMap({...doc.data(), 'id': doc.id}))
        .where((animal) => animal.isArchived)
        .toList();
  }

  // READ ONE ANIMAL
  Future<Animal?> getAnimalById(String id) async {
    final doc = await _animals.doc(id).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return Animal.fromMap({...doc.data()!, 'id': doc.id});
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
      isArchived: animal.isArchived,
      createdAt: animal.createdAt,
      updatedAt: DateTime.now(),
      imageUrl: animal.imageUrl,
    );

    await _animals.doc(animal.id).update(updatedAnimal.toMap());
  }

  // ARCHIVE
  Future<void> archiveAnimal(String id) async {
    await _animals.doc(id).update({
      'isArchived': true,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  // RESTORE
  Future<void> restoreAnimal(String id) async {
    await _animals.doc(id).update({
      'isArchived': false,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  // DELETE PERMANENTLY
  Future<void> deleteAnimal(String id) async {
    await _animals.doc(id).delete();
  }
}
