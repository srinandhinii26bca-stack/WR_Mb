import 'package:material_ui/material_ui.dart';

import '../core/theme/app_spacing.dart';
import '../core/utils/quantity_converter.dart';

/// Compact kitchen unit chips (`tsp`, `tbsp`, `cup`, `g`, `ml`) that quickly
/// attach or swap the unit in a connected quantity [TextEditingController].
class QuantityUnitChips extends StatelessWidget {
  const QuantityUnitChips({super.key, required this.controller});

  final TextEditingController controller;

  void _applyUnit(KitchenUnit unit) {
    final current = controller.text.trim();
    final String updated;
    if (current.isEmpty) {
      updated = unit == KitchenUnit.cup ? '1 cup' : '1 ${unit.symbol}';
    } else {
      final parsed = QuantityConverter.parseQuantity(current);
      if (parsed != null) {
        updated = unit.formatWithAmount(parsed.amount);
      } else {
        final numeric = QuantityConverter.parseNumber(current);
        if (numeric != null) {
          updated = unit.formatWithAmount(numeric);
        } else {
          updated = '$current ${unit.symbol}';
        }
      }
    }
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs - 2,
      runSpacing: AppSpacing.xxs,
      children: [
        for (final unit in QuantityConverter.quickUnits)
          ActionChip(
            visualDensity: VisualDensity.compact,
            label: Text(unit.label),
            onPressed: () => _applyUnit(unit),
          ),
      ],
    );
  }
}
