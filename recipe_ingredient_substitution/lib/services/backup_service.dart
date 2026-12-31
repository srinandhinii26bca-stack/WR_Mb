import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';
import '../models/cooking_note.dart';
import '../models/original_ingredient_entry.dart';
import '../models/saved_substitution_item.dart';
import '../models/substitution_card_record.dart';

/// Thrown when a backup JSON payload is malformed or incompatible.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Parsed backup payload containing all user-created offline reference data.
class BackupPayload {
  const BackupPayload({
    required this.schemaVersion,
    required this.exportedAt,
    required this.substitutionCards,
    required this.originalIngredients,
    required this.cookingNotes,
    required this.customSubstitutions,
    required this.favoriteIngredientIds,
    required this.favoriteSubstitutionKeys,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final List<SubstitutionCardRecord> substitutionCards;
  final List<OriginalIngredientEntry> originalIngredients;
  final List<CookingNote> cookingNotes;
  final List<SavedSubstitutionItem> customSubstitutions;
  final Set<String> favoriteIngredientIds;
  final Set<String> favoriteSubstitutionKeys;

  int get totalItemCount =>
      substitutionCards.length +
      originalIngredients.length +
      cookingNotes.length +
      customSubstitutions.length;
}

/// Metadata describing a locally stored backup file.
class LocalBackupFile {
  const LocalBackupFile({
    required this.file,
    required this.fileName,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final File file;
  final String fileName;
  final int sizeBytes;
  final DateTime modifiedAt;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
  }
}

/// Handles exporting saved substitution records to JSON/CSV and restoring
/// backups from local files or pasted JSON strings.
class BackupService {
  const BackupService();

  static const int currentSchemaVersion = 1;
  static const String backupsFolderName = 'backups';

  static const List<String> csvHeaders = [
    'Original Ingredient',
    'Category',
    'Original Quantity',
    'Substitute Ingredient',
    'Replacement Quantity',
    'Cooking Experience',
    'Preparation Instructions',
    'Taste Difference',
    'Texture Changes',
    'Other Observations',
    'Rating',
    'Dietary Tags',
    'Favourite',
    'Usage Count',
    'Created At',
    'Updated At',
  ];

  /// Encodes all user data into a formatted, versioned JSON backup string.
  String exportToJson({
    required List<SubstitutionCardRecord> substitutionCards,
    required List<OriginalIngredientEntry> originalIngredients,
    required List<CookingNote> cookingNotes,
    required List<SavedSubstitutionItem> customSubstitutions,
    required Set<String> favoriteIngredientIds,
    required Set<String> favoriteSubstitutionKeys,
    DateTime? exportedAt,
  }) {
    final map = <String, dynamic>{
      'app': AppConstants.appName,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'substitutionCards': substitutionCards.map((c) => c.toJson()).toList(),
      'originalIngredients': originalIngredients
          .map((o) => o.toJson())
          .toList(),
      'cookingNotes': cookingNotes.map((n) => n.toJson()).toList(),
      'customSubstitutions': customSubstitutions
          .map((s) => s.toJson())
          .toList(),
      'favoriteIngredientIds': favoriteIngredientIds.toList()..sort(),
      'favoriteSubstitutionKeys': favoriteSubstitutionKeys.toList()..sort(),
    };

    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Encodes saved substitution cards (one row per substitute option) into an
  /// RFC 4180-compliant CSV string ready for spreadsheets.
  String exportToCsv({
    required List<SubstitutionCardRecord> substitutionCards,
  }) {
    final buffer = StringBuffer()..writeln(csvHeaders.map(_escapeCsv).join(','));

    for (final card in substitutionCards) {
      final tags = card.dietaryTags.map((tag) => tag.label).join('; ');
      final options = card.substitutes.isEmpty
          ? const [SubstituteOption(name: '')]
          : card.substitutes;

      for (final sub in options) {
        final row = <String>[
          card.originalName,
          card.category,
          card.originalQuantity ?? '',
          sub.name,
          sub.quantity ?? '',
          card.experience,
          card.preparationInstructions,
          card.tasteDifference,
          card.textureChanges,
          card.otherObservations,
          card.rating?.toString() ?? '',
          tags,
          card.isFavorite ? 'Yes' : 'No',
          card.usageCount.toString(),
          card.createdAt.toIso8601String(),
          card.updatedAt.toIso8601String(),
        ];
        buffer.writeln(row.map(_escapeCsv).join(','));
      }
    }

    return buffer.toString();
  }

  static String _escapeCsv(String value) {
    final needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Parses and validates a JSON backup string. Throws [BackupFormatException]
  /// when invalid or unsupported.
  BackupPayload parseBackupJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const BackupFormatException('Backup data is empty.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (error) {
      throw BackupFormatException(
        'Invalid JSON format: ${error.message}. Check that the full backup text was copied.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException(
        'Invalid backup structure: expected a JSON object.',
      );
    }

    final root = decoded;
    final hasKnownSection =
        root.containsKey('substitutionCards') ||
        root.containsKey('originalIngredients') ||
        root.containsKey('cookingNotes') ||
        root.containsKey('customSubstitutions');
    if (!hasKnownSection) {
      throw const BackupFormatException(
        'This JSON does not appear to be a Recipe Ingredient Substitution backup.',
      );
    }

    final version = root['schemaVersion'] as int? ?? 1;
    if (version > currentSchemaVersion) {
      throw BackupFormatException(
        'Backup version $version is newer than supported version $currentSchemaVersion.',
      );
    }

    List<T> parseList<T>(
      String key,
      T Function(Map<String, dynamic> json) parser,
    ) {
      final raw = root[key];
      if (raw == null) return const [];
      if (raw is! List<dynamic>) {
        throw BackupFormatException('Invalid "$key" section in backup.');
      }
      return raw.whereType<Map<String, dynamic>>().map(parser).toList();
    }

    Set<String> parseStringSet(String key) {
      final raw = root[key];
      if (raw == null) return const {};
      if (raw is! List<dynamic>) {
        throw BackupFormatException('Invalid "$key" section in backup.');
      }
      return raw.whereType<String>().toSet();
    }

    return BackupPayload(
      schemaVersion: version,
      exportedAt:
          DateTime.tryParse(root['exportedAt'] as String? ?? '') ??
          DateTime.now(),
      substitutionCards: parseList(
        'substitutionCards',
        SubstitutionCardRecord.fromJson,
      ),
      originalIngredients: parseList(
        'originalIngredients',
        OriginalIngredientEntry.fromJson,
      ),
      cookingNotes: parseList('cookingNotes', CookingNote.fromJson),
      customSubstitutions: parseList(
        'customSubstitutions',
        SavedSubstitutionItem.fromJson,
      ),
      favoriteIngredientIds: parseStringSet('favoriteIngredientIds'),
      favoriteSubstitutionKeys: parseStringSet('favoriteSubstitutionKeys'),
    );
  }

  Future<Directory> _resolveBackupDirectory({Directory? baseDirectory}) async {
    final base = baseDirectory ?? await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, backupsFolderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Writes [content] to a timestamped file inside the local backups folder.
  Future<File> saveExportFile({
    required String content,
    required String extension,
    Directory? baseDirectory,
    DateTime? timestamp,
  }) async {
    final dir = await _resolveBackupDirectory(baseDirectory: baseDirectory);
    final dt = timestamp ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${dt.year}-${two(dt.month)}-${two(dt.day)}_${two(dt.hour)}${two(dt.minute)}${two(dt.second)}';
    final fileName = 'recipe_substitutions_$stamp.$extension';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(content, encoding: utf8);
    return file;
  }

  /// Lists locally saved `.json` and `.csv` export files, newest first.
  Future<List<LocalBackupFile>> listBackupFiles({
    Directory? baseDirectory,
  }) async {
    final dir = await _resolveBackupDirectory(baseDirectory: baseDirectory);
    final entities = await dir.list().toList();
    final files = <LocalBackupFile>[];

    for (final entity in entities) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (!name.endsWith('.json') && !name.endsWith('.csv')) continue;
      final stat = await entity.stat();
      files.add(
        LocalBackupFile(
          file: entity,
          fileName: name,
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
        ),
      );
    }

    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  Future<BackupPayload> loadBackupFromFile(File file) async {
    final content = await file.readAsString(encoding: utf8);
    return parseBackupJson(content);
  }
}
