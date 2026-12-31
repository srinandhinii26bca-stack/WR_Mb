import 'dietary_tag.dart';

/// Sort options for displaying saved substitution cards.
enum CardSortOption {
  recentlyAdded('Recently Added'),
  alphabetical('Alphabetical (A–Z)'),
  favoritesFirst('Favourites First'),
  mostUsed('Most Used');

  const CardSortOption(this.label);
  final String label;
}

/// A single substitute option inside a [SubstitutionCardRecord].
class SubstituteOption {
  const SubstituteOption({required this.name, this.quantity});

  final String name;
  final String? quantity;

  bool get hasQuantity => quantity != null && quantity!.trim().isNotEmpty;

  String get displayQuantity => hasQuantity ? quantity!.trim() : 'As needed';

  factory SubstituteOption.fromJson(Map<String, dynamic> json) {
    final rawQty = json['quantity'] as String?;
    return SubstituteOption(
      name: json['name'] as String? ?? '',
      quantity: (rawQty != null && rawQty.trim().isNotEmpty)
          ? rawQty.trim()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    if (hasQuantity) 'quantity': quantity!.trim(),
  };
}

/// Structured substitution card combining an original ingredient, one or more
/// substitute ingredients, personal cooking notes, and usage metadata.
class SubstitutionCardRecord {
  const SubstitutionCardRecord({
    required this.id,
    required this.originalName,
    required this.category,
    this.originalQuantity,
    required this.substitutes,
    this.experience = '',
    this.preparationInstructions = '',
    this.tasteDifference = '',
    this.textureChanges = '',
    this.otherObservations = '',
    this.rating,
    this.dietaryTags = const [],
    this.isFavorite = false,
    this.usageCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String originalName;
  final String category;
  final String? originalQuantity;
  final List<SubstituteOption> substitutes;
  final String experience;
  final String preparationInstructions;
  final String tasteDifference;
  final String textureChanges;
  final String otherObservations;
  final int? rating;
  final List<DietaryTag> dietaryTags;
  final bool isFavorite;
  final int usageCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasOriginalQuantity =>
      originalQuantity != null && originalQuantity!.trim().isNotEmpty;

  bool get hasCookingNotes =>
      experience.trim().isNotEmpty ||
      preparationInstructions.trim().isNotEmpty ||
      tasteDifference.trim().isNotEmpty ||
      textureChanges.trim().isNotEmpty ||
      otherObservations.trim().isNotEmpty ||
      rating != null;

  SubstitutionCardRecord copyWith({
    bool? isFavorite,
    int? usageCount,
    DateTime? updatedAt,
  }) {
    return SubstitutionCardRecord(
      id: id,
      originalName: originalName,
      category: category,
      originalQuantity: originalQuantity,
      substitutes: substitutes,
      experience: experience,
      preparationInstructions: preparationInstructions,
      tasteDifference: tasteDifference,
      textureChanges: textureChanges,
      otherObservations: otherObservations,
      rating: rating,
      dietaryTags: dietaryTags,
      isFavorite: isFavorite ?? this.isFavorite,
      usageCount: usageCount ?? this.usageCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory SubstitutionCardRecord.fromJson(Map<String, dynamic> json) {
    final rawQty = json['originalQuantity'] as String?;
    final rawSubs = (json['substitutes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SubstituteOption.fromJson)
        .toList();
    final rawTags = (json['dietaryTags'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .map(DietaryTag.fromName)
        .whereType<DietaryTag>()
        .toList();

    return SubstitutionCardRecord(
      id: json['id'] as String? ?? '',
      originalName: json['originalName'] as String? ?? '',
      category: json['category'] as String? ?? 'Other Ingredients',
      originalQuantity: (rawQty != null && rawQty.trim().isNotEmpty)
          ? rawQty.trim()
          : null,
      substitutes: rawSubs,
      experience: json['experience'] as String? ?? '',
      preparationInstructions: json['preparationInstructions'] as String? ?? '',
      tasteDifference: json['tasteDifference'] as String? ?? '',
      textureChanges: json['textureChanges'] as String? ?? '',
      otherObservations: json['otherObservations'] as String? ?? '',
      rating: json['rating'] as int?,
      dietaryTags: rawTags,
      isFavorite: json['isFavorite'] as bool? ?? false,
      usageCount: json['usageCount'] as int? ?? 0,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'originalName': originalName,
    'category': category,
    if (hasOriginalQuantity) 'originalQuantity': originalQuantity!.trim(),
    'substitutes': substitutes.map((s) => s.toJson()).toList(),
    'experience': experience,
    'preparationInstructions': preparationInstructions,
    'tasteDifference': tasteDifference,
    'textureChanges': textureChanges,
    'otherObservations': otherObservations,
    if (rating != null) 'rating': rating,
    'dietaryTags': dietaryTags.map((t) => t.name).toList(),
    'isFavorite': isFavorite,
    'usageCount': usageCount,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}
