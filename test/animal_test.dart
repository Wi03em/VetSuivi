import 'package:flutter_test/flutter_test.dart';
import 'package:vetsuivi/features/animal_management/models/animal.dart';

void main() {
  group('Animal Model Tests', () {
    final now = DateTime(2026, 11, 25);

    test('Créer un animal correctement', () {
      final animal = Animal(
        id: 'animal_001',
        name: 'Bella',
        identificationNumber: 'TN-001',
        species: AnimalSpecies.bovin,
        breed: 'Holstein',
        sex: AnimalSex.female,
        weight: 450.0,
        status: AnimalStatus.active,
        createdAt: now,
        updatedAt: now,
      );

      expect(animal.id, 'animal_001');
      expect(animal.name, 'Bella');
      expect(animal.category, AnimalCategory.elevage);
      expect(animal.species, AnimalSpecies.bovin);
    });

    test('Convertir Animal en Map puis reconstruire Animal', () {
      final animal = Animal(
        id: 'animal_002',
        name: 'Minou',
        species: AnimalSpecies.chat,
        sex: AnimalSex.male,
        birthDate: DateTime(2025, 5, 10),
        weight: 4.5,
        createdAt: now,
        updatedAt: now,
      );

      final map = animal.toMap();
      final reconstructedAnimal = Animal.fromMap(map);

      expect(reconstructedAnimal.id, animal.id);
      expect(reconstructedAnimal.name, animal.name);
      expect(reconstructedAnimal.species, animal.species);
      expect(reconstructedAnimal.category, AnimalCategory.domestique);
      expect(reconstructedAnimal.weight, animal.weight);
      expect(reconstructedAnimal.birthDate, animal.birthDate);
    });

    test('Refuser un poids inférieur ou égal à zéro', () {
      expect(
        () => Animal(
          id: 'animal_003',
          species: AnimalSpecies.ovin,
          sex: AnimalSex.female,
          weight: 0,
          createdAt: now,
          updatedAt: now,
        ),
        throwsArgumentError,
      );
    });
  });
}
