import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';

class AnimalService {
  final CollectionReference<Map<String, dynamic>> _animalsCollection =
      FirebaseFirestore.instance.collection('animals');

  /// Enregistrer un animal avec son ID comme identifiant du document.
  /// Si le document existe déjà, il ne sera pas écrasé.
  Future<void> addAnimal(Animal animal) async {
    final document = _animalsCollection.doc(animal.id);

    final snapshot = await document.get();

    if (snapshot.exists) {
      throw Exception('Cet animal existe déjà dans Firestore.');
    }

    await document.set(animal.toMap());
  }

  /// Récupérer tous les animaux en temps réel.
  Stream<List<Animal>> getAnimals() {
    return _animalsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return Animal.fromMap({...data, 'id': doc.id});
      }).toList();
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
}
