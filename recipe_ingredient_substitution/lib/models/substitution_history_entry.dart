class SubstitutionHistoryEntry {
  const SubstitutionHistoryEntry({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.substitutionName,
    required this.viewedAt,
  });

  final String id;
  final String ingredientId;
  final String ingredientName;
  final String substitutionName;
  final DateTime viewedAt;

  factory SubstitutionHistoryEntry.fromJson(Map<String, dynamic> json) {
    return SubstitutionHistoryEntry(
      id: json['id'] as String? ?? '',
      ingredientId: json['ingredientId'] as String? ?? '',
      ingredientName: json['ingredientName'] as String? ?? '',
      substitutionName: json['substitutionName'] as String? ?? '',
      viewedAt:
          DateTime.tryParse(json['viewedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'ingredientId': ingredientId,
    'ingredientName': ingredientName,
    'substitutionName': substitutionName,
    'viewedAt': viewedAt.toIso8601String(),
  };
}
