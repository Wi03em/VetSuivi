import 'package:material_ui/material_ui.dart';

import '../models/animal.dart';
import '../services/animal_service.dart';

class AnimalsListScreen extends StatefulWidget {
  const AnimalsListScreen({super.key});

  @override
  State<AnimalsListScreen> createState() => _AnimalsListScreenState();
}

class _AnimalsListScreenState extends State<AnimalsListScreen> {
  final AnimalService _animalService = AnimalService();

  bool _isSaving = false;

  Future<void> _addBella() async {
    setState(() {
      _isSaving = true;
    });

    final now = DateTime(2026, 11, 25);

    final bella = Animal(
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

    try {
      await _animalService.addAnimal(bella);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bella a été enregistrée avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Animal Management')),
      body: StreamBuilder<List<Animal>>(
        stream: _animalService.getAnimals(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Erreur lors du chargement des animaux.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final animals = snapshot.data ?? [];

          final bellaExists = animals.any(
            (animal) => animal.id == 'animal_001',
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: bellaExists || _isSaving ? null : _addBella,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add),
                    label: Text(
                      bellaExists
                          ? 'Bella est déjà enregistrée'
                          : 'Enregistrer Bella (test)',
                    ),
                  ),
                ),
              ),

              Expanded(
                child: animals.isEmpty
                    ? const Center(
                        child: Text(
                          'Aucun animal enregistré pour le moment.',
                          style: TextStyle(fontSize: 16),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: animals.length,
                        itemBuilder: (context, index) {
                          final animal = animals[index];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.pets),
                              ),
                              title: Text(animal.name ?? 'Sans nom'),
                              subtitle: Text(
                                '${animal.species.name} • '
                                '${animal.breed ?? 'Race non précisée'}',
                              ),
                              trailing: Text('${animal.weight ?? '-'} kg'),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
