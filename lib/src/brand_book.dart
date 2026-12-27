import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'brand.dart';
import 'document.dart';

/// All the brands in one file.
class BrandBook {
  BrandBook._(this._brands, this.defaultBrand, this.warnings);

  /// Reads a decoded brand file.
  ///
  /// Throws a [BrandConfigException] that lists every error at once.
  factory BrandBook.fromJson(Map<String, Object?> json) {
    final doc = BrandDocument.resolve(json);
    if (doc.hasErrors) throw BrandConfigException(doc.issues);
    final brands = {
      for (final MapEntry(:key, :value) in doc.brands.entries)
        // ignore: invalid_use_of_protected_member
        key: Brand.fromSource(key, value, doc.features),
    };
    return BrandBook._(brands, brands[doc.defaultBrand]!, doc.issues);
  }

  /// Reads a brand file from JSON text.
  factory BrandBook.parse(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw BrandConfigException([
        BrandIssue.error(r'$', 'not valid JSON: ${e.message}'),
      ]);
    }
    if (json is! Map<String, Object?>) {
      throw const BrandConfigException([
        BrandIssue.error(r'$', 'expected a JSON object'),
      ]);
    }
    return BrandBook.fromJson(json);
  }

  /// Loads a brand file from the app's assets.
  ///
  /// Warnings are printed in debug mode.
  static Future<BrandBook> load(String asset, {AssetBundle? bundle}) async {
    final book = BrandBook.parse(
      await (bundle ?? rootBundle).loadString(asset),
    );
    if (kDebugMode) {
      for (final w in book.warnings) {
        debugPrint('brand_kit: $asset: $w');
      }
    }
    return book;
  }

  final Map<String, Brand> _brands;

  /// The brand to start with.
  final Brand defaultBrand;

  /// Things that look wrong but don't stop the file from working.
  final List<BrandIssue> warnings;

  /// Every brand, in the order of the file.
  List<Brand> get brands => List.unmodifiable(_brands.values);

  /// The brand called [id], or null.
  Brand? operator [](String id) => _brands[id];
}
