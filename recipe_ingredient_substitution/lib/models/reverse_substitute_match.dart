import 'ingredient.dart';
import 'substitution.dart';
import 'substitution_card_record.dart';

/// Search direction for ingredient substitution lookup.
enum IngredientSearchMode { byOriginal, bySubstitute }

/// Reverse match linking a substitute ingredient back to a saved
/// [SubstitutionCardRecord] whose original ingredient it can replace.
class ReverseCardMatch {
  const ReverseCardMatch({required this.card, required this.substitute});

  final SubstitutionCardRecord card;
  final SubstituteOption substitute;
}

/// Reverse match linking a substitute ingredient back to an [Ingredient]
/// guide whose original ingredient it can replace.
class ReverseGuideMatch {
  const ReverseGuideMatch({
    required this.ingredient,
    required this.substitution,
  });

  final Ingredient ingredient;
  final Substitution substitution;
}
