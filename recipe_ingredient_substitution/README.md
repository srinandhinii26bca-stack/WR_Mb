# Recipe Ingredient Substitution

An offline-first Flutter Android mobile application for finding smart recipe ingredient substitutions with dietary filters and saved favorites.

## Project Setup

- **Framework:** Flutter (3.50.4 / Dart 3.14.4)
- **Primary Target:** Android (`com.example.recipe_ingredient_substitution`)
- **UI:** Material 3 (`package:material_ui/material_ui.dart`) with light & dark themes
- **State Management:** `provider`
- **Local Storage:** `shared_preferences` (offline-first)

## Folder Structure

```text
recipe_ingredient_substitution/
├── android/                  # Android platform & Gradle configuration
├── assets/
│   ├── data/                 # Offline substitution JSON dataset
│   ├── icons/                # Custom app icons
│   └── images/               # Image assets
├── lib/
│   ├── main.dart             # Entrypoint & MultiProvider bootstrap
│   ├── app.dart              # MaterialApp, theme, routes, bottom nav shell
│   ├── core/
│   │   ├── constants/        # App constants, storage keys, strings
│   │   ├── theme/            # Material 3 colors and ThemeData (light/dark)
│   │   └── utils/            # Formatting helpers
│   ├── models/               # Data models (Ingredient, Substitution, DietaryTag, History)
│   ├── providers/            # ChangeNotifier state providers
│   ├── routes/               # Named routes & generator
│   ├── screens/              # Feature screens (home, search, saved, settings, detail)
│   ├── services/             # LocalStorageService & SubstitutionRepository
│   └── widgets/              # Reusable UI components
└── test/
    ├── unit/                 # Unit tests for models/services
    └── widget_test.dart      # App shell smoke test
```

## Dependencies

- `material_ui`: Material 3 UI toolkit
- `provider`: State management
- `shared_preferences`: Offline preferences, bookmarks, and history
- `intl`: Date/time and display formatting
- `uuid`: Unique IDs for history/custom entries
- `cupertino_icons`: Icon support

## Getting Started

```bash
cd recipe_ingredient_substitution
flutter pub get
flutter analyze
flutter test
flutter run
```
