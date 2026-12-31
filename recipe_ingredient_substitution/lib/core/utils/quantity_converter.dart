/// Common kitchen measurement units supported by the quantity converter.
enum KitchenUnit {
  tsp('tsp', 'teaspoons', 5.0),
  tbsp('tbsp', 'tablespoons', 15.0),
  cup('cup', 'cups', 240.0),
  gram('g', 'grams', 1.0),
  ml('ml', 'milliliters', 1.0),
  oz('oz', 'ounces', 30.0);

  const KitchenUnit(this.symbol, this.label, this.mlEquivalent);

  final String symbol;
  final String label;

  /// Approximate metric volume/weight equivalent (water-equivalent baseline:
  /// 1 tsp = 5 ml ≈ 5 g, 1 tbsp = 15 ml ≈ 15 g, 1 cup = 240 ml ≈ 240 g).
  final double mlEquivalent;

  String formatWithAmount(double amount) {
    final formatted = QuantityConverter.formatAmount(amount);
    if (this == KitchenUnit.cup) {
      return '$formatted ${amount <= 1.0 + 0.01 ? 'cup' : 'cups'}';
    }
    return '$formatted $symbol';
  }

  static KitchenUnit? tryParse(String raw) {
    final token = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    return switch (token) {
      'tsp' || 'teaspoon' || 'teaspoons' => KitchenUnit.tsp,
      'tbsp' || 'tbs' || 'tablespoon' || 'tablespoons' => KitchenUnit.tbsp,
      'c' || 'cup' || 'cups' => KitchenUnit.cup,
      'g' || 'gm' || 'gram' || 'grams' => KitchenUnit.gram,
      'ml' || 'milliliter' || 'milliliters' => KitchenUnit.ml,
      'oz' || 'ounce' || 'ounces' => KitchenUnit.oz,
      _ => null,
    };
  }
}

/// Parsed amount and kitchen unit extracted from a recipe quantity string.
class ParsedQuantity {
  const ParsedQuantity({required this.amount, required this.unit});

  final double amount;
  final KitchenUnit unit;

  double get baseMl => amount * unit.mlEquivalent;
}

/// Utility for parsing, scaling, formatting, and converting kitchen quantities
/// between teaspoons, tablespoons, cups, grams, milliliters, and ounces.
abstract final class QuantityConverter {
  static const List<KitchenUnit> quickUnits = [
    KitchenUnit.tsp,
    KitchenUnit.tbsp,
    KitchenUnit.cup,
    KitchenUnit.gram,
    KitchenUnit.ml,
  ];

  static final RegExp _leadingQuantityPattern = RegExp(
    r'^\s*(\d+\s+\d+/\d+|\d+/\d+|\d+(?:\.\d+)?)\s*([a-zA-Z]+)',
  );

  static final RegExp _inlineAmountPattern = RegExp(
    r'(\d+\s+\d+/\d+|\d+/\d+|\d+(?:\.\d+)?)(\s*)(tsp|teaspoons?|tbsp|tablespoons?|cups?|grams?|g\b|ml\b|oz|ounces?)',
    caseSensitive: false,
  );

  /// Converts [amount] from one [KitchenUnit] to another.
  static double convert({
    required double amount,
    required KitchenUnit from,
    required KitchenUnit to,
  }) {
    if (from == to) return amount;
    final inMl = amount * from.mlEquivalent;
    return inMl / to.mlEquivalent;
  }

  /// Parses the leading numeric amount and unit from text like `"1 1/2 cups"`,
  /// `"3/4 tbsp"`, or `"200 g"`. Returns `null` if no recognized unit is found.
  static ParsedQuantity? parseQuantity(String raw) {
    final match = _leadingQuantityPattern.firstMatch(raw);
    if (match == null) return null;

    final amount = parseNumber(match.group(1)!);
    final unit = KitchenUnit.tryParse(match.group(2)!);
    if (amount == null || amount <= 0 || unit == null) return null;

    return ParsedQuantity(amount: amount, unit: unit);
  }

  /// Parses whole numbers, decimals, simple fractions (`3/4`), or mixed
  /// fractions (`1 1/2`).
  static double? parseNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.contains(' ')) {
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length == 2) {
        final whole = double.tryParse(parts[0]);
        final frac = _parseSimpleFraction(parts[1]);
        if (whole != null && frac != null) return whole + frac;
      }
      return null;
    }

    if (trimmed.contains('/')) {
      return _parseSimpleFraction(trimmed);
    }
    return double.tryParse(trimmed);
  }

  static double? _parseSimpleFraction(String raw) {
    final parts = raw.split('/');
    if (parts.length != 2) return null;
    final num = double.tryParse(parts[0].trim());
    final den = double.tryParse(parts[1].trim());
    if (num == null || den == null || den == 0) return null;
    return num / den;
  }

  /// Scales every recognized kitchen quantity inside [text] by [factor].
  /// For example, `"3/4 cup yogurt + 1/4 cup water"` scaled by `2` becomes
  /// `"1 1/2 cups yogurt + 1/2 cup water"`.
  static String scaleQuantityText(String text, double factor) {
    if ((factor - 1.0).abs() < 0.001) return text;
    return text.replaceAllMapped(_inlineAmountPattern, (match) {
      final parsed = parseNumber(match.group(1)!);
      if (parsed == null) return match.group(0)!;
      final scaled = parsed * factor;
      final formatted = formatAmount(scaled);
      final spacer = match.group(2) ?? ' ';
      final rawUnit = match.group(3)!;
      final unit = KitchenUnit.tryParse(rawUnit);
      if (unit == KitchenUnit.cup) {
        final cupWord = scaled <= 1.0 + 0.01 ? 'cup' : 'cups';
        return '$formatted$spacer$cupWord';
      }
      return '$formatted$spacer$rawUnit';
    });
  }

  /// Formats a numeric amount into clean cooking notation using common
  /// kitchen fractions when close (`1/4`, `1/3`, `1/2`, `2/3`, `3/4`).
  static String formatAmount(double value) {
    if (value <= 0) return '0';
    final whole = value.floor();
    final remainder = value - whole;

    if (remainder < 0.04) {
      return '$whole';
    }
    if (remainder > 0.96) {
      return '${whole + 1}';
    }

    const fractions = <(double, String)>[
      (1 / 4, '1/4'),
      (1 / 3, '1/3'),
      (1 / 2, '1/2'),
      (2 / 3, '2/3'),
      (3 / 4, '3/4'),
    ];
    for (final (target, label) in fractions) {
      if ((remainder - target).abs() < 0.04) {
        return whole == 0 ? label : '$whole $label';
      }
    }

    if (value >= 10) {
      return value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(1);
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Returns a compact list of equivalent kitchen quantities for [parsed].
  static List<String> commonEquivalents(ParsedQuantity parsed) {
    const displayUnits = [
      KitchenUnit.cup,
      KitchenUnit.tbsp,
      KitchenUnit.tsp,
      KitchenUnit.gram,
    ];
    return [
      for (final unit in displayUnits)
        if (unit != parsed.unit)
          unit.formatWithAmount(
            convert(amount: parsed.amount, from: parsed.unit, to: unit),
          ),
    ];
  }
}
