import 'dietary_tag.dart';

class Substitution {
  const Substitution({
    required this.id,
    required this.name,
    required this.ratio,
    required this.bestFor,
    required this.notes,
    required this.dietaryTags,
    required this.confidence,
    this.isCustom = false,
    this.addedAt,
  });

  final String id;
  final String name;
  final String ratio;
  final String bestFor;
  final String notes;
  final List<DietaryTag> dietaryTags;
  final String confidence;
  final bool isCustom;
  final DateTime? addedAt;

  factory Substitution.fromJson(Map<String, dynamic> json) {
    final rawTags = (json['dietaryTags'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .map(DietaryTag.fromName)
        .whereType<DietaryTag>()
        .toList();

    return Substitution(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      ratio: json['ratio'] as String? ?? '',
      bestFor: json['bestFor'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      dietaryTags: rawTags,
      confidence: json['confidence'] as String? ?? 'Medium',
      isCustom: json['isCustom'] as bool? ?? false,
      addedAt: json['addedAt'] != null
          ? DateTime.tryParse(json['addedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'ratio': ratio,
    'bestFor': bestFor,
    'notes': notes,
    'dietaryTags': dietaryTags.map((tag) => tag.name).toList(),
    'confidence': confidence,
    'isCustom': isCustom,
    if (addedAt != null) 'addedAt': addedAt!.toIso8601String(),
  };
}
