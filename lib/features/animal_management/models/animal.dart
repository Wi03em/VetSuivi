enum AnimalCategory { elevage, domestique }

enum AnimalSpecies {
  bovin(AnimalCategory.elevage),
  ovin(AnimalCategory.elevage),
  caprin(AnimalCategory.elevage),
  equin(AnimalCategory.elevage),
  volaille(AnimalCategory.elevage),
  camelide(AnimalCategory.elevage),
  chien(AnimalCategory.domestique),
  chat(AnimalCategory.domestique),
  lapin(AnimalCategory.domestique),
  oiseau(AnimalCategory.domestique);

  const AnimalSpecies(this.category);

  final AnimalCategory category;
}

enum AnimalSex { male, female, unknown }

enum AnimalStatus { active, deceased, sold, transferred }

class Animal {
  final String id;
  final String? name;
  final String? identificationNumber;
  final AnimalSpecies species;
  final String? breed;
  final AnimalSex sex;
  final DateTime? birthDate;
  final double? weight;
  final String? color;
  final AnimalStatus status;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? imageUrl;

  Animal({
    required this.id,
    this.name,
    this.identificationNumber,
    required this.species,
    this.breed,
    required this.sex,
    this.birthDate,
    this.weight,
    this.color,
    this.status = AnimalStatus.active,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError('L’identifiant de l’animal est obligatoire.');
    }

    if (weight != null && weight! <= 0) {
      throw ArgumentError('Le poids doit être supérieur à zéro.');
    }
  }

  AnimalCategory get category => species.category;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'identificationNumber': identificationNumber,
      'category': category.name,
      'species': species.name,
      'breed': breed,
      'sex': sex.name,
      'birthDate': birthDate?.toIso8601String(),
      'weight': weight,
      'color': color,
      'status': status.name,
      'isArchived': isArchived,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'imageUrl': imageUrl,
    };
  }

  factory Animal.fromMap(Map<String, dynamic> map) {
    return Animal(
      id: map['id'] as String,
      name: map['name'] as String?,
      identificationNumber: map['identificationNumber'] as String?,
      species: AnimalSpecies.values.byName(map['species'] as String),
      breed: map['breed'] as String?,
      sex: AnimalSex.values.byName(map['sex'] as String),
      birthDate: map['birthDate'] == null
          ? null
          : DateTime.parse(map['birthDate'] as String),
      weight: (map['weight'] as num?)?.toDouble(),
      color: map['color'] as String?,
      status: AnimalStatus.values.byName(map['status'] as String? ?? 'active'),
      isArchived: map['isArchived'] as bool? ?? false,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      imageUrl: map['imageUrl'] as String?,
    );
  }
}
