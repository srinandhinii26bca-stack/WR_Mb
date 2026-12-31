/// Personal cooking note recording experiences and observations for a
/// recipe ingredient or substitution.
class CookingNote {
  const CookingNote({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    this.substitutionName = '',
    this.experience = '',
    this.preparationInstructions = '',
    this.tasteDifference = '',
    this.textureChanges = '',
    this.otherObservations = '',
    this.rating,
    required this.updatedAt,
  });

  final String id;
  final String ingredientId;
  final String ingredientName;
  final String substitutionName;
  final String experience;
  final String preparationInstructions;
  final String tasteDifference;
  final String textureChanges;
  final String otherObservations;
  final int? rating;
  final DateTime updatedAt;

  bool get hasAnyContent =>
      experience.trim().isNotEmpty ||
      preparationInstructions.trim().isNotEmpty ||
      tasteDifference.trim().isNotEmpty ||
      textureChanges.trim().isNotEmpty ||
      otherObservations.trim().isNotEmpty;

  factory CookingNote.fromJson(Map<String, dynamic> json) {
    return CookingNote(
      id: json['id'] as String? ?? '',
      ingredientId: json['ingredientId'] as String? ?? '',
      ingredientName: json['ingredientName'] as String? ?? '',
      substitutionName: json['substitutionName'] as String? ?? '',
      experience: json['experience'] as String? ?? '',
      preparationInstructions: json['preparationInstructions'] as String? ?? '',
      tasteDifference: json['tasteDifference'] as String? ?? '',
      textureChanges: json['textureChanges'] as String? ?? '',
      otherObservations: json['otherObservations'] as String? ?? '',
      rating: json['rating'] as int?,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ingredientId': ingredientId,
    'ingredientName': ingredientName,
    'substitutionName': substitutionName,
    'experience': experience,
    'preparationInstructions': preparationInstructions,
    'tasteDifference': tasteDifference,
    'textureChanges': textureChanges,
    'otherObservations': otherObservations,
    if (rating != null) 'rating': rating,
    'updatedAt': updatedAt.toIso8601String(),
  };
}
