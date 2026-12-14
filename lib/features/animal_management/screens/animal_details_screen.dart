import 'package:material_ui/material_ui.dart';

import '../../medical_records/screens/medical_records_screen.dart';
import '../models/animal.dart';
import '../repositories/animal_repository.dart';
import 'edit_animal_screen.dart';

class AnimalDetailsScreen extends StatefulWidget {
  final Animal animal;

  const AnimalDetailsScreen({super.key, required this.animal});

  @override
  State<AnimalDetailsScreen> createState() => _AnimalDetailsScreenState();
}

class _AnimalDetailsScreenState extends State<AnimalDetailsScreen> {
  final AnimalRepository _repository = AnimalRepository();
  void _openMedicalRecords() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedicalRecordsScreen(animalId: widget.animal.id),
      ),
    );
  }

  Future<void> _editAnimal() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditAnimalScreen(animal: widget.animal),
      ),
    );

    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _archiveAnimal() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archiver cet animal ?'),
        content: Text(
          'Voulez-vous archiver '
          '${widget.animal.name ?? widget.animal.species.name} ? '
          'Ses données et ses dossiers médicaux seront conservés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archiver'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.archiveAnimal(widget.animal.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Animal archivé avec succès.')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l’archivage : $e')),
      );
    }
  }

  String _displayName() {
    final name = widget.animal.name;

    if (name != null && name.trim().isNotEmpty) {
      return name;
    }

    return widget.animal.species.name;
  }

  String _sexLabel() {
    switch (widget.animal.sex) {
      case AnimalSex.male:
        return 'Mâle';
      case AnimalSex.female:
        return 'Femelle';
      case AnimalSex.unknown:
        return 'Inconnu';
    }
  }

  String _statusLabel() {
    switch (widget.animal.status) {
      case AnimalStatus.active:
        return 'Actif';
      case AnimalStatus.deceased:
        return 'Décédé';
      case AnimalStatus.sold:
        return 'Vendu';
      case AnimalStatus.transferred:
        return 'Transféré';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _buildAnimalImage() {
    final imageUrl = widget.animal.imageUrl;

    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        height: 220,
        width: double.infinity,
        color: Colors.teal.shade50,
        child: Icon(Icons.pets, size: 80, color: Colors.teal.shade300),
      );
    }

    return Image.network(
      imageUrl,
      height: 220,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          height: 220,
          color: Colors.teal.shade50,
          child: Icon(Icons.pets, size: 80, color: Colors.teal.shade300),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;

    return Scaffold(
      appBar: AppBar(title: const Text('Détails de l’animal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: _buildAnimalImage(),
            ),

            const SizedBox(height: 20),

            Text(
              _displayName(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

            Text(
              '${animal.species.name}'
              '${animal.breed != null ? ' • ${animal.breed}' : ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 15),
            ),

            const SizedBox(height: 24),

            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informations générales',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Divider(height: 24),

                    _buildDetailRow(
                      'Numéro ID',
                      animal.identificationNumber ?? 'Non renseigné',
                    ),

                    _buildDetailRow('Espèce', animal.species.name),

                    _buildDetailRow('Race', animal.breed ?? 'Non renseignée'),

                    _buildDetailRow('Sexe', _sexLabel()),

                    _buildDetailRow(
                      'Date de naissance',
                      animal.birthDate == null
                          ? 'Non renseignée'
                          : _formatDate(animal.birthDate!),
                    ),

                    _buildDetailRow(
                      'Poids',
                      animal.weight == null
                          ? 'Non renseigné'
                          : '${animal.weight} kg',
                    ),

                    _buildDetailRow(
                      'Couleur',
                      animal.color ?? 'Non renseignée',
                    ),

                    _buildDetailRow('Statut', _statusLabel()),

                    _buildDetailRow(
                      'Date d’ajout',
                      _formatDate(animal.createdAt),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _openMedicalRecords,
              icon: const Icon(Icons.medical_services_outlined),
              label: const Text('Dossiers médicaux'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _editAnimal,
              icon: const Icon(Icons.edit),
              label: const Text('Modifier'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _archiveAnimal,
              icon: const Icon(Icons.archive_outlined),
              label: const Text('Archiver'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.orange.shade800,
                side: BorderSide(color: Colors.orange.shade300),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
