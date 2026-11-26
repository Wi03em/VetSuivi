import 'package:material_ui/material_ui.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';
import 'add_animal_screen.dart';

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

  void _loadAnimals() {
    _animalsFuture = _repository.getAnimals();
  }

  Future<void> _refresh() async {
    setState(_loadAnimals);
    await _animalsFuture;
  }

  Future<void> _openAddScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddAnimalScreen()),
    );

    if (result == true && mounted) {
      setState(_loadAnimals);
    }
  }

  Future<void> _deleteAnimal(Animal animal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Animal'),
        content: Text(
          'Are you sure you want to delete '
          '${animal.name ?? animal.species.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.deleteAnimal(animal.id);

      if (!mounted) return;

      setState(_loadAnimals);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error deleting animal: $e')));
    }
  }

  String _displayName(Animal animal) {
    if (animal.name != null && animal.name!.trim().isNotEmpty) {
      return animal.name!;
    }
    return animal.species.name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Animal Management')),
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
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.teal.shade50,
                          child: Icon(
                            Icons.pets,
                            color: Colors.teal.shade700,
                            size: 28,
                          ),
                        ),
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
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: () => _deleteAnimal(animal),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                        ),
                      ],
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
