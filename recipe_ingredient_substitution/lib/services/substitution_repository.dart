import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../models/ingredient.dart';

class SubstitutionRepository {
  const SubstitutionRepository({this.bundle});

  final AssetBundle? bundle;

  Future<List<Ingredient>> loadIngredients() async {
    final assetBundle = bundle ?? rootBundle;
    final rawJson = await assetBundle.loadString(
      AppConstants.substitutionsAssetPath,
    );
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Ingredient.fromJson)
        .toList();
  }
}
