import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/core/utils/form_validators.dart';

void main() {
  group('FormValidators.validateIngredientName', () {
    test('rejects empty, whitespace, too-short, and non-letter names', () {
      expect(FormValidators.validateIngredientName(''), isNotNull);
      expect(FormValidators.validateIngredientName('   '), isNotNull);
      expect(FormValidators.validateIngredientName('A'), isNotNull);
      expect(FormValidators.validateIngredientName('1234'), isNotNull);
      expect(FormValidators.validateIngredientName('---'), isNotNull);
    });

    test('rejects duplicate names unless explicitly ignored during edit', () {
      final existing = ['Buttermilk', 'Heavy Cream'];
      expect(
        FormValidators.validateIngredientName(
          'buttermilk',
          existingNames: existing,
        ),
        isNotNull,
      );
      expect(
        FormValidators.validateIngredientName(
          'Buttermilk',
          existingNames: existing,
          ignoreName: 'Buttermilk',
        ),
        isNull,
      );
      expect(
        FormValidators.validateIngredientName(
          'Sour Cream',
          existingNames: existing,
        ),
        isNull,
      );
    });
  });

  group('FormValidators.validateQuantity', () {
    test('allows empty optional quantities and valid kitchen expressions', () {
      expect(FormValidators.validateQuantity(''), isNull);
      expect(FormValidators.validateQuantity('1 cup'), isNull);
      expect(FormValidators.validateQuantity('1 1/2 tbsp'), isNull);
      expect(FormValidators.validateQuantity('2.5 tsp'), isNull);
      expect(FormValidators.validateQuantity('200 g'), isNull);
      expect(
        FormValidators.validateQuantity('3/4 cup yogurt + 1/4 cup water'),
        isNull,
      );
      expect(FormValidators.validateQuantity('to taste'), isNull);
      expect(FormValidators.validateQuantity('pinch'), isNull);
    });

    test('rejects negative, zero, divide-by-zero, and symbol-only inputs', () {
      expect(
        FormValidators.validateQuantity('', isRequired: true),
        isNotNull,
      );
      expect(FormValidators.validateQuantity('-2 cups'), contains('negative'));
      expect(
        FormValidators.validateQuantity('0 tbsp'),
        contains('greater than zero'),
      );
      expect(
        FormValidators.validateQuantity('1/0 cup'),
        contains('divide by zero'),
      );
      expect(FormValidators.validateQuantity('@@@'), isNotNull);
    });
  });

  test('hasDuplicateNames detects case-insensitive duplicate entries', () {
    expect(
      FormValidators.hasDuplicateNames(['Greek Yogurt', 'greek yogurt']),
      isTrue,
    );
    expect(
      FormValidators.hasDuplicateNames(['Greek Yogurt', 'Coconut Cream']),
      isFalse,
    );
  });
}
