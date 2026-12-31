import 'package:material_ui/material_ui.dart';

/// Consistent spacing scale (4pt grid) used across the app.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(md, sm, md, xl);
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
}

/// Consistent border radii for cards, inputs, chips, and badges.
abstract final class AppRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius heroRadius = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius badgeRadius = BorderRadius.all(
    Radius.circular(pill),
  );
}
