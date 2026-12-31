import 'substitution.dart';

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.category,
    required this.defaultUnit,
    required this.description,
    required this.substitutions,
  });

  final String id;
  final String name;
  final String category;
  final String defaultUnit;
  final String description;
  final List<Substitution> substitutions;

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    final rawSubs = (json['substitutions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Substitution.fromJson)
        .toList();

    return Ingredient(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      defaultUnit: json['defaultUnit'] as String? ?? '1 unit',
      description: json['description'] as String? ?? '',
      substitutions: rawSubs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'defaultUnit': defaultUnit,
    'description': description,
    'substitutions': substitutions.map((sub) => sub.toJson()).toList(),
  };
}
