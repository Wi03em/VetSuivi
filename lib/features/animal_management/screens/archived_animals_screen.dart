import 'package:material_ui/material_ui.dart';

import '../models/animal.dart';
import '../repositories/animal_repository.dart';

class ArchivedAnimalsScreen extends StatefulWidget {
  const ArchivedAnimalsScreen({super.key});

  @override
  State<ArchivedAnimalsScreen> createState() => _ArchivedAnimalsScreenState();
}

class _ArchivedAnimalsScreenState extends State<ArchivedAnimalsScreen> {
  final AnimalRepository _repository = AnimalRepository();

  late Future<List<Animal>> _archivedAnimalsFuture;

  @override
  void initState() {
    super.initState();
    _loadArchivedAnimals();
  }

  void _loadArchivedAnimals() {
    _archivedAnimalsFuture = _repository.getArchivedAnimals();
  }

  Future<void> _refresh() async {
    setState(_loadArchivedAnimals);
    await _archivedAnimalsFuture;
  }

  // Restaurer un animal.
  Future<void> _restoreAnimal(Animal animal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurer cet animal ?'),
        content: Text(
          'Voulez-vous restaurer '
          '${animal.name ?? animal.species.name} ? '
          'Il apparaîtra de nouveau dans la liste principale.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restaurer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.restoreAnimal(animal.id);

      if (!mounted) return;

      setState(_loadArchivedAnimals);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal restauré avec succès.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la restauration : $e')),
      );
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
        backgroundColor: Colors.orange.shade50,
        child: Icon(Icons.pets, color: Colors.orange.shade700, size: 30),
      );
    }

    return CircleAvatar(
      radius: 32,
      backgroundColor: Colors.orange.shade50,
      child: ClipOval(
        child: Image.network(
          imageUrl,
          width: 64,
          height: 64,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Icon(Icons.pets, color: Colors.orange.shade700, size: 30);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Archived Animals')),
      body: FutureBuilder<List<Animal>>(
        future: _archivedAnimalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load archived animals.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(_loadArchivedAnimals),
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
                    Icon(
                      Icons.archive_outlined,
                      size: 70,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No archived animals',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Archived animals will appear here.',
                      textAlign: TextAlign.center,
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
                              const SizedBox(height: 4),
                              Text(
                                'Status: ${animal.status.name}',
                                style: const TextStyle(
                                  color: Colors.orange,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Bouton Restaurer.
                        IconButton(
                          tooltip: 'Restaurer',
                          onPressed: () => _restoreAnimal(animal),
                          icon: const Icon(Icons.restore, color: Colors.green),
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
    );
  }
}
