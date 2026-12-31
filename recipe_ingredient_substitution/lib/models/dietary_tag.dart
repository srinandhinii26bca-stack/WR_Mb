enum DietaryTag {
  vegan('Vegan'),
  vegetarian('Vegetarian'),
  dairyFree('Dairy-Free'),
  glutenFree('Gluten-Free'),
  eggFree('Egg-Free'),
  nutFree('Nut-Free');

  const DietaryTag(this.label);
  final String label;

  static DietaryTag? fromName(String value) {
    for (final tag in DietaryTag.values) {
      if (tag.name == value) {
        return tag;
      }
    }
    return null;
  }
}
