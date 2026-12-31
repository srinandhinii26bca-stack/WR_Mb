import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/ingredient.dart';

void main() {
  test('Ingredient.fromJson parses substitutions and dietary tags', () {
    final json = <String, dynamic>{
      'id': 'buttermilk',
      'name': 'Buttermilk',
      'category': 'Dairy',
      'defaultUnit': '1 cup',
      'description': 'Acidic milk product for baking.',
      'substitutions': [
        <String, dynamic>{
          'id': 'sub_oat_milk_vinegar',
          'name': 'Plant Milk + Vinegar',
          'ratio': '1 cup oat milk + 1 tbsp vinegar',
          'bestFor': 'Vegan baking',
          'notes': 'Let sit 5 minutes.',
          'dietaryTags': ['vegan', 'dairyFree', 'unknownTag'],
          'confidence': 'High',
        },
      ],
    };

    final ingredient = Ingredient.fromJson(json);

    expect(ingredient.id, 'buttermilk');
    expect(ingredient.substitutions, hasLength(1));
    expect(
      ingredient.substitutions.first.dietaryTags,
      containsAll([DietaryTag.vegan, DietaryTag.dairyFree]),
    );
    expect(ingredient.substitutions.first.dietaryTags, hasLength(2));
  });
}
