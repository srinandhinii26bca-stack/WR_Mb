import 'substitution.dart';

/// Represents a substitution linked to its parent ingredient for dashboard
/// lists (recently added & favorites).
class SavedSubstitutionItem {
  const SavedSubstitutionItem({
    required this.ingredientId,
    required this.ingredientName,
    required this.category,
    required this.defaultUnit,
    required this.substitution,
    required this.savedAt,
  });

  final String ingredientId;
  final String ingredientName;
  final String category;
  final String defaultUnit;
  final Substitution substitution;
  final DateTime savedAt;

  String get compositeKey => '$ingredientId::${substitution.id}';

  factory SavedSubstitutionItem.fromJson(Map<String, dynamic> json) {
    return SavedSubstitutionItem(
      ingredientId: json['ingredientId'] as String? ?? '',
      ingredientName: json['ingredientName'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      defaultUnit: json['defaultUnit'] as String? ?? '1 unit',
      substitution: Substitution.fromJson(
        json['substitution'] as Map<String, dynamic>? ?? const {},
      ),
      savedAt:
          DateTime.tryParse(json['savedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'ingredientId': ingredientId,
    'ingredientName': ingredientName,
    'category': category,
    'defaultUnit': defaultUnit,
    'substitution': substitution.toJson(),
    'savedAt': savedAt.toIso8601String(),
  };
}
