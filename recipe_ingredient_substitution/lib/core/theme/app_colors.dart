import 'package:material_ui/material_ui.dart';

/// Cooking- and nutrition-inspired color palette.
abstract final class AppColors {
  // Brand hues: Fresh herb sage, warm terracotta, toasted saffron
  static const Color herbGreen = Color(0xFF2F6F4E);
  static const Color herbGreenDeep = Color(0xFF1F4E36);
  static const Color terracotta = Color(0xFFC96A3B);
  static const Color saffron = Color(0xFFD99A2B);

  // Light mode neutral surfaces (warm parchment/linen feel)
  static const Color lightBackground = Color(0xFFFAF7F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceTint = Color(0xFFF3EEE6);
  static const Color lightBorder = Color(0xFFE6DFD3);
  static const Color lightTextPrimary = Color(0xFF1F241F);
  static const Color lightTextSecondary = Color(0xFF5A625A);

  // Dark mode neutral surfaces (deep espresso & roasted herb)
  static const Color darkBackground = Color(0xFF141814);
  static const Color darkSurface = Color(0xFF1C221C);
  static const Color darkSurfaceTint = Color(0xFF252D25);
  static const Color darkBorder = Color(0xFF2E382E);
  static const Color darkTextPrimary = Color(0xFFF2EFE9);
  static const Color darkTextSecondary = Color(0xFFB3BCB2);

  // Semantic confidence / dietary accents
  static const Color confidenceHighBgLight = Color(0xFFE3F2E9);
  static const Color confidenceHighFgLight = Color(0xFF1E5C3B);
  static const Color confidenceHighBgDark = Color(0xFF1B3A29);
  static const Color confidenceHighFgDark = Color(0xFF8FD9AE);

  static const Color confidenceMedBgLight = Color(0xFFFBF0DA);
  static const Color confidenceMedFgLight = Color(0xFF8A5B0E);
  static const Color confidenceMedBgDark = Color(0xFF3E3016);
  static const Color confidenceMedFgDark = Color(0xFFF4CA79);

  // Warm category tints
  static const Color dairyTint = Color(0xFF4A7C9B);
  static const Color bakingTint = Color(0xFFC96A3B);
  static const Color grainTint = Color(0xFFB0842A);
  static const Color oilTint = Color(0xFF5B8A3C);
}
