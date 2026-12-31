import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/models/cooking_note.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/ingredient.dart';
import 'package:recipe_ingredient_substitution/models/original_ingredient_entry.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';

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

  test('OriginalIngredientEntry handles optional quantity cleanly', () {
    final withQty = OriginalIngredientEntry(
      id: 'orig_1',
      name: 'Buttermilk',
      category: 'Dairy',
      quantity: '1 cup',
      addedAt: DateTime(2026, 12, 31),
    );
    final roundTrippedWithQty = OriginalIngredientEntry.fromJson(
      withQty.toJson(),
    );
    expect(roundTrippedWithQty.hasQuantity, isTrue);
    expect(roundTrippedWithQty.quantity, '1 cup');

    final withoutQty = OriginalIngredientEntry(
      id: 'orig_2',
      name: 'Paprika',
      category: 'Spices & Herbs',
      addedAt: DateTime(2026, 12, 31),
    );
    final roundTrippedWithoutQty = OriginalIngredientEntry.fromJson(
      withoutQty.toJson(),
    );
    expect(roundTrippedWithoutQty.hasQuantity, isFalse);
    expect(roundTrippedWithoutQty.displayQuantity, 'As needed');
  });

  test('CookingNote serializes all observation sections cleanly', () {
    final note = CookingNote(
      id: 'note_1',
      ingredientId: 'buttermilk',
      ingredientName: 'Buttermilk',
      substitutionName: 'Milk + Lemon Juice',
      experience: 'Worked great in Sunday pancakes.',
      preparationInstructions: 'Rest 8 minutes before mixing.',
      tasteDifference: 'Slightly milder tang.',
      textureChanges: 'Fluffy crumb and tender edges.',
      otherObservations: 'Use fresh lemon juice for best acidity.',
      rating: 5,
      updatedAt: DateTime(2026, 12, 31, 12, 30),
    );

    final roundTripped = CookingNote.fromJson(note.toJson());
    expect(roundTripped.hasAnyContent, isTrue);
    expect(roundTripped.substitutionName, 'Milk + Lemon Juice');
    expect(roundTripped.preparationInstructions, 'Rest 8 minutes before mixing.');
    expect(roundTripped.tasteDifference, 'Slightly milder tang.');
    expect(roundTripped.textureChanges, 'Fluffy crumb and tender edges.');
    expect(
      roundTripped.otherObservations,
      'Use fresh lemon juice for best acidity.',
    );
    expect(roundTripped.rating, 5);
  });

  test('SubstitutionCardRecord round-trips combined sections cleanly', () {
    final card = SubstitutionCardRecord(
      id: 'card_1',
      originalName: 'Egg',
      category: 'Baking',
      originalQuantity: '1 large egg',
      substitutes: const [
        SubstituteOption(
          name: 'Flax Egg',
          quantity: '1 tbsp ground flaxseed + 3 tbsp water',
        ),
        SubstituteOption(name: 'Applesauce'),
      ],
      experience: 'Great in banana muffins.',
      preparationInstructions: 'Rest flax mixture for 5 minutes.',
      tasteDifference: 'Mildly nutty.',
      textureChanges: 'Slightly denser crumb.',
      otherObservations: 'Best for dense baked goods.',
      rating: 4,
      dietaryTags: const [DietaryTag.vegan, DietaryTag.eggFree],
      isFavorite: true,
      createdAt: DateTime(2026, 12, 31, 12, 0),
      updatedAt: DateTime(2026, 12, 31, 12, 30),
    );

    final decoded = SubstitutionCardRecord.fromJson(card.toJson());
    expect(decoded.originalName, 'Egg');
    expect(decoded.hasOriginalQuantity, isTrue);
    expect(decoded.substitutes, hasLength(2));
    expect(decoded.substitutes.last.displayQuantity, 'As needed');
    expect(decoded.hasCookingNotes, isTrue);
    expect(decoded.isFavorite, isTrue);
    expect(decoded.dietaryTags, containsAll([DietaryTag.vegan]));
  });
}
