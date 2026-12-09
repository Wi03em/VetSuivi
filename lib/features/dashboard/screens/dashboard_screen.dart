import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../animal_management/repositories/animal_repository.dart';
import '../../animal_management/models/animal.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onSeeAll,
    this.onOpenAnimal,
    this.onNewConsultation,
    this.onAddAnimal,
    this.onSearch,
  });

  final VoidCallback? onSeeAll;
  final VoidCallback? onOpenAnimal;
  final VoidCallback? onNewConsultation;
  final VoidCallback? onAddAnimal;
  final ValueChanged<String>? onSearch;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AnimalRepository _animalRepository = AnimalRepository();

  late Future<List<Animal>> _animalsFuture;

  @override
  void initState() {
    super.initState();
    _loadAnimals();
  }

  void _loadAnimals() {
    _animalsFuture = _animalRepository.getAnimals();
  }

  Future<void> _refreshDashboard() async {
    setState(() {
      _loadAnimals();
    });

    await _animalsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshDashboard,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            children: [
              // En-tête
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bonjour, Docteur',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tableau de bord',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      'Dr',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Recherche
              AppSearchField(
                hint: 'Rechercher un animal ou un propriétaire',
                onChanged: widget.onSearch,
              ),

              const SizedBox(height: 24),

              // Statistiques
              const SectionTitle('Vue d’ensemble'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: FutureBuilder<List<Animal>>(
                      future: _animalsFuture,
                      builder: (context, snapshot) {
                        String value = '...';

                        if (snapshot.hasData) {
                          value = snapshot.data!.length.toString();
                        } else if (snapshot.hasError) {
                          value = '!';
                        }

                        return _StatTile(
                          value: value,
                          label: 'Animaux actifs',
                          icon: Icons.pets,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: _StatTile(
                      value: '—',
                      label: 'Vaccins à venir',
                      icon: Icons.vaccines,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: _StatTile(
                      value: '—',
                      label: 'En retard',
                      icon: Icons.warning_amber_rounded,
                      warning: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Activités du jour
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SectionTitle('À traiter aujourd’hui'),
                  TextButton(
                    onPressed: widget.onSeeAll,
                    child: const Text(
                      'Voir tout',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 24,
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.event_note_outlined,
                      size: 38,
                      color: AppColors.muted,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Aucune activité affichée',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Les rappels et les consultations du jour '
                      'apparaîtront ici lorsque leurs données '
                      'seront connectées.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Actions rapides
              const SectionTitle('Actions rapides'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: widget.onNewConsultation,
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text(
                        'Nouvelle consultation',
                        textAlign: TextAlign.center,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onAddAnimal,
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text(
                        'Ajouter un animal',
                        textAlign: TextAlign.center,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 14,
                        ),
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Carte de statistique
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
    this.warning = false,
  });

  final String value;
  final String label;
  final IconData icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warning ? AppColors.warning : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: warning ? null : Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: warning ? AppColors.warningText : AppColors.primary,
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: warning ? AppColors.warningText : AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1.3,
              color: warning ? AppColors.warningInk : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
