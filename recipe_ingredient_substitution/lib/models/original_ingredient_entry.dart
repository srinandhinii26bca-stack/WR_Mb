/// Represents a missing original ingredient entered by the user.
class OriginalIngredientEntry {
  const OriginalIngredientEntry({
    required this.id,
    required this.name,
    required this.category,
    this.quantity,
    required this.addedAt,
  });

  final String id;
  final String name;
  final String category;
  final String? quantity;
  final DateTime addedAt;

  bool get hasQuantity => quantity != null && quantity!.trim().isNotEmpty;

  String get displayQuantity => hasQuantity ? quantity!.trim() : 'As needed';

  factory OriginalIngredientEntry.fromJson(Map<String, dynamic> json) {
    final rawQuantity = json['quantity'] as String?;
    return OriginalIngredientEntry(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      quantity: (rawQuantity != null && rawQuantity.trim().isNotEmpty)
          ? rawQuantity.trim()
          : null,
      addedAt:
          DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    if (hasQuantity) 'quantity': quantity!.trim(),
    'addedAt': addedAt.toIso8601String(),
  };
}
