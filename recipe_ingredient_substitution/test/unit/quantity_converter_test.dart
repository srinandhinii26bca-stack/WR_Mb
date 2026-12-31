import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/core/utils/quantity_converter.dart';

void main() {
  test('converts between cups, tablespoons, teaspoons, grams, and ml', () {
    expect(
      QuantityConverter.convert(
        amount: 1,
        from: KitchenUnit.cup,
        to: KitchenUnit.tbsp,
      ),
      closeTo(16, 0.001),
    );
    expect(
      QuantityConverter.convert(
        amount: 1,
        from: KitchenUnit.cup,
        to: KitchenUnit.tsp,
      ),
      closeTo(48, 0.001),
    );
    expect(
      QuantityConverter.convert(
        amount: 1,
        from: KitchenUnit.cup,
        to: KitchenUnit.gram,
      ),
      closeTo(240, 0.001),
    );
    expect(
      QuantityConverter.convert(
        amount: 1,
        from: KitchenUnit.tbsp,
        to: KitchenUnit.tsp,
      ),
      closeTo(3, 0.001),
    );
    expect(
      QuantityConverter.convert(
        amount: 1,
        from: KitchenUnit.tbsp,
        to: KitchenUnit.ml,
      ),
      closeTo(15, 0.001),
    );
  });

  test('parses whole, decimal, simple fraction, and mixed quantities', () {
    final mixed = QuantityConverter.parseQuantity('1 1/2 cups');
    expect(mixed, isNotNull);
    expect(mixed!.amount, closeTo(1.5, 0.001));
    expect(mixed.unit, KitchenUnit.cup);

    final fraction = QuantityConverter.parseQuantity('3/4 tbsp');
    expect(fraction, isNotNull);
    expect(fraction!.amount, closeTo(0.75, 0.001));
    expect(fraction.unit, KitchenUnit.tbsp);

    final grams = QuantityConverter.parseQuantity('200 g');
    expect(grams, isNotNull);
    expect(grams!.amount, 200);
    expect(grams.unit, KitchenUnit.gram);
  });

  test('scales compound replacement ratios cleanly', () {
    expect(
      QuantityConverter.scaleQuantityText(
        '3/4 cup plain yogurt + 1/4 cup water',
        2.0,
      ),
      '1 1/2 cups plain yogurt + 1/2 cup water',
    );
    expect(
      QuantityConverter.scaleQuantityText('1 tbsp lemon juice', 3.0),
      '3 tbsp lemon juice',
    );
  });

  test('formats cooking amounts using friendly fractions', () {
    expect(QuantityConverter.formatAmount(0.25), '1/4');
    expect(QuantityConverter.formatAmount(0.5), '1/2');
    expect(QuantityConverter.formatAmount(1.75), '1 3/4');
    expect(QuantityConverter.formatAmount(2.0), '2');
  });
}
