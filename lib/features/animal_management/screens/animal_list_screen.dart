import 'package:material_ui/material_ui.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';
import 'add_animal_screen.dart';
import 'animal_details_screen.dart';
import 'archived_animals_screen.dart';

class AnimalListScreen extends StatefulWidget {
  const AnimalListScreen({super.key});

  @override
  State<AnimalListScreen> createState() => _AnimalListScreenState();
}

class _AnimalListScreenState extends State<AnimalListScreen> {
  final AnimalRepository _repository = AnimalRepository();

  late Future<List<Animal>> _animalsFuture;

  @override
  void initState() {
    super.initState();
    _loadAnimals();
  }

  // Charger les animaux non archivés.
  void _loadAnimals() {
    _animalsFuture = _repository.getAnimals();
  }

  // Actualiser la liste.
  Future<void> _refresh() async {
    setState(_loadAnimals);
    await _animalsFuture;
  }

  // Ouvrir la page d'ajout.
  Future<void> _openAddScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddAnimalScreen()),
    );

    if (result == true && mounted) {
      setState(_loadAnimals);
    }
  }

  // Ouvrir la fiche détaillée d'un animal.
  Future<void> _openDetailsScreen(Animal animal) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AnimalDetailsScreen(animal: animal)),
    );

    if (result == true && mounted) {
      setState(_loadAnimals);
    }
  }

  // Ouvrir la page des animaux archivés.
  Future<void> _openArchivedScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ArchivedAnimalsScreen()),
    );

    if (mounted) {
      setState(_loadAnimals);
    }
  }

  // Afficher le nom de l'animal.
  String _displayName(Animal animal) {
    if (animal.name != null && animal.name!.trim().isNotEmpty) {
      return animal.name!;
    }

    return animal.species.name;
  }

  // Afficher la photo ou l'icône par défaut.
  Widget _buildAnimalImage(Animal animal) {
    final imageUrl = animal.imageUrl;

    if (imageUrl == null || imageUrl.isEmpty) {
      return CircleAvatar(
        radius: 32,
        backgroundColor: Colors.teal.shade50,
        child: Icon(Icons.pets, color: Colors.teal.shade700, size: 30),
      );
    }

    return CircleAvatar(
      radius: 32,
      backgroundColor: Colors.teal.shade50,
      child: ClipOval(
        child: Image.network(
          imageUrl,
          width: 64,
          height: 64,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Icon(Icons.pets, color: Colors.teal.shade700, size: 30);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Animal Management'),
        actions: [
          IconButton(
            tooltip: 'Archived Animals',
            icon: const Icon(Icons.archive_outlined),
            onPressed: _openArchivedScreen,
          ),
        ],
      ),

      body: FutureBuilder<List<Animal>>(
        future: _animalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load animals.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(_loadAnimals),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final animals = snapshot.data ?? [];

          if (animals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.pets, size: 70, color: Colors.teal.shade200),
                    const SizedBox(height: 16),
                    const Text(
                      'No animals registered yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Start by adding your first animal.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _openAddScreen,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Animal'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: animals.length,
              itemBuilder: (context, index) {
                final animal = animals[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _openDetailsScreen(animal),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          // Photo de l'animal.
                          _buildAnimalImage(animal),

                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _displayName(animal),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${animal.species.name}'
                                  '${animal.breed != null ? ' • ${animal.breed}' : ''}',
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Sex: ${animal.sex.name}'
                                  '${animal.weight != null ? ' • ${animal.weight} kg' : ''}',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                                if (animal.identificationNumber != null)
                                  Text(
                                    'ID: ${animal.identificationNumber}',
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                              ],
                            ),
                          ),

                          const Icon(Icons.chevron_right, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddScreen,
        icon: const Icon(Icons.add),
        label: const Text('Add Animal'),
      ),
    );
  }
}
