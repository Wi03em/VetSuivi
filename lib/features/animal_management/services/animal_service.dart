import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';

class AnimalService {
  final CollectionReference<Map<String, dynamic>> _animalsCollection =
      FirebaseFirestore.instance.collection('animals');

  /// Ajouter un animal.
  Future<void> addAnimal(Animal animal) async {
    final document = _animalsCollection.doc(animal.id);
    final snapshot = await document.get();

    if (snapshot.exists) {
      throw Exception('Cet animal existe déjà dans Firestore.');
    }

    await document.set(animal.toMap());
  }

  /// Récupérer les animaux non archivés.
  Stream<List<Animal>> getAnimals() {
    return _animalsCollection.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Animal.fromMap({...doc.data(), 'id': doc.id}))
          .where((animal) => !animal.isArchived)
          .toList();
    });
  }

  /// Récupérer les animaux archivés.
  Stream<List<Animal>> getArchivedAnimals() {
    return _animalsCollection.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Animal.fromMap({...doc.data(), 'id': doc.id}))
          .where((animal) => animal.isArchived)
          .toList();
    });
  }

  /// Récupérer un animal par son identifiant.
  Future<Animal?> getAnimalById(String animalId) async {
    final snapshot = await _animalsCollection.doc(animalId).get();

    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }

    return Animal.fromMap({...snapshot.data()!, 'id': snapshot.id});
  }

  /// Modifier les informations d'un animal.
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
    );

    await _animalsCollection.doc(animal.id).update(updatedAnimal.toMap());
  }

  /// Archiver un animal sans supprimer ses données.
  Future<void> archiveAnimal(String animalId) async {
    await _animalsCollection.doc(animalId).update({
      'isArchived': true,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Restaurer un animal archivé.
  Future<void> restoreAnimal(String animalId) async {
    await _animalsCollection.doc(animalId).update({
      'isArchived': false,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }
}
