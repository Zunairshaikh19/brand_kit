import 'package:flutter/foundation.dart';

import 'brand.dart';
import 'brand_book.dart';
import 'document.dart';

/// Holds the active brand and tells the app when it changes.
class BrandController extends ChangeNotifier {
  /// Starts with the brand called [initialBrand].
  ///
  /// A null or empty id means the default brand, so you can pass
  /// `String.fromEnvironment('BRAND')` straight in. An unknown id throws an
  /// [ArgumentError], because shipping the wrong brand is worse than a crash
  /// on the first run.
  BrandController(this.book, {String? initialBrand})
    : _selected = initialBrand == null || initialBrand.isEmpty
          ? book.defaultBrand
          : _find(book, initialBrand);

  /// The brands to choose from.
  final BrandBook book;

  Brand _selected;
  Brand? _remote;
  Map<String, bool> _overrides = const {};
  Brand? _effective;

  /// The active brand, with remote changes and feature overrides applied.
  Brand get brand => _effective ??= _overrides.isEmpty
      ? _remote ?? _selected
      : (_remote ?? _selected).merge({'features': _overrides});

  /// Features changed with [overrideFeature].
  Map<String, bool> get featureOverrides => Map.unmodifiable(_overrides);

  /// Switches to the brand called [id].
  ///
  /// Remote changes and feature overrides belong to the old brand, so they are
  /// dropped.
  void select(String id) {
    final next = _find(book, id);
    if (identical(next, _selected) && _remote == null && _overrides.isEmpty) {
      return;
    }
    _selected = next;
    _remote = null;
    _overrides = const {};
    _changed();
  }

  /// Applies changes from a server over the bundled brand.
  ///
  /// [patch] has the same shape as a brand in the file, and replaces any
  /// earlier patch. A bad patch throws a [BrandConfigException] and leaves the
  /// app as it was.
  void applyRemote(Map<String, Object?> patch) {
    _remote = _selected.merge(patch);
    _changed();
  }

  /// Goes back to the bundled brand.
  void clearRemote() {
    if (_remote == null) return;
    _remote = null;
    _changed();
  }

  /// Turns a feature on or off for now, for a debug menu or a test.
  ///
  /// Pass null to go back to what the brand says.
  void overrideFeature(String feature, bool? enabled) {
    assert(
      book.defaultBrand.knownFeatures.contains(feature) ||
          brand.knownFeatures.contains(feature),
      'No brand mentions a feature called "$feature".',
    );
    if (_overrides[feature] == enabled) return;
    _overrides = {..._overrides}..remove(feature);
    if (enabled != null) _overrides[feature] = enabled;
    _changed();
  }

  void _changed() {
    _effective = null;
    notifyListeners();
  }

  static Brand _find(BrandBook book, String id) =>
      book[id] ??
      (throw ArgumentError.value(
        id,
        'id',
        'No such brand. Known brands: ${book.brands.map((b) => b.id).join(', ')}',
      ));
}
