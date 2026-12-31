/// Centralized, user-friendly validators for ingredient names, duplicate
/// checks, and kitchen quantities across all app forms.
abstract final class FormValidators {
  static final RegExp _hasLetterPattern = RegExp(r'[a-zA-Z]');
  static final RegExp _leadingNumberPattern = RegExp(
    r'^\s*(-?\d+\s+\d+/\d+|-?\d+/\d+|-?\d+(?:\.\d+)?)',
  );
  static final RegExp _invalidOnlySymbolsPattern = RegExp(r'^[^a-zA-Z0-9]+$');

  static const Set<String> _qualitativeAmounts = {
    'pinch',
    'a pinch',
    'dash',
    'a dash',
    'to taste',
    'as needed',
    'handful',
    'splash',
  };

  /// Validates an ingredient or substitute name. Checks empty input, minimum
  /// length, letter presence, and optional duplicate names.
  static String? validateIngredientName(
    String? value, {
    String label = 'Ingredient name',
    Iterable<String> existingNames = const [],
    String? ignoreName,
    String? duplicateMessage,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$label is required.';
    }
    if (trimmed.length < 2) {
      return '$label must be at least 2 characters.';
    }
    if (!_hasLetterPattern.hasMatch(trimmed)) {
      return 'Please enter a valid $label using letters.';
    }

    final normalized = trimmed.toLowerCase();
    final normalizedIgnore = ignoreName?.trim().toLowerCase();
    if (normalized != normalizedIgnore) {
      final isDuplicate = existingNames.any(
        (existing) => existing.trim().toLowerCase() == normalized,
      );
      if (isDuplicate) {
        return duplicateMessage ?? '"$trimmed" already exists.';
      }
    }
    return null;
  }

  /// Validates an optional or required kitchen quantity.
  ///
  /// Rejects negative values, zero values, division by zero, and
  /// punctuation-only strings while allowing friendly amounts like `"1 cup"`,
  /// `"1 1/2 tbsp"`, `"200 g"`, `"3/4 cup yogurt + 1/4 cup water"`, or
  /// `"to taste"`.
  static String? validateQuantity(
    String? value, {
    bool isRequired = false,
    String label = 'Quantity',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isRequired ? '$label is required.' : null;
    }

    if (_qualitativeAmounts.contains(trimmed.toLowerCase())) {
      return null;
    }

    if (_invalidOnlySymbolsPattern.hasMatch(trimmed)) {
      return 'Enter a valid $label (e.g., 1 cup, 2 tbsp, 150 g).';
    }

    if (trimmed.contains('/0')) {
      return '$label cannot divide by zero.';
    }

    final match = _leadingNumberPattern.firstMatch(trimmed);
    if (match != null) {
      final parsed = _parseSignedNumber(match.group(1)!);
      if (parsed == null) {
        return 'Enter a valid $label (e.g., 1 cup, 1/2 tbsp, 150 g).';
      }
      if (parsed < 0) {
        return '$label cannot be negative.';
      }
      if (parsed == 0) {
        return '$label must be greater than zero.';
      }
    } else if (!_hasLetterPattern.hasMatch(trimmed)) {
      return 'Enter a valid $label (e.g., 1 cup, 2 tbsp, 150 g).';
    }

    return null;
  }

  static double? _parseSignedNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains(' ')) {
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length == 2) {
        final whole = double.tryParse(parts[0]);
        final frac = _parseFraction(parts[1]);
        if (whole != null && frac != null) {
          return whole < 0 ? whole - frac : whole + frac;
        }
      }
      return null;
    }
    if (trimmed.contains('/')) {
      return _parseFraction(trimmed);
    }
    return double.tryParse(trimmed);
  }

  static double? _parseFraction(String raw) {
    final parts = raw.split('/');
    if (parts.length != 2) return null;
    final num = double.tryParse(parts[0].trim());
    final den = double.tryParse(parts[1].trim());
    if (num == null || den == null || den == 0) return null;
    return num / den;
  }

  /// Checks whether a list of raw substitute names contains case-insensitive
  /// duplicates.
  static bool hasDuplicateNames(Iterable<String> names) {
    final seen = <String>{};
    for (final raw in names) {
      final normalized = raw.trim().toLowerCase();
      if (normalized.isEmpty) continue;
      if (!seen.add(normalized)) {
        return true;
      }
    }
    return false;
  }
}
