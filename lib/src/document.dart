// Pure Dart on purpose: the command line checker runs this without Flutter.
import 'contrast.dart';

/// A decoded JSON object.
typedef Json = Map<String, Object?>;

/// One problem found in a brand file.
class BrandIssue {
  /// Creates an error.
  const BrandIssue.error(this.path, this.message) : isError = true;

  /// Creates a warning.
  const BrandIssue.warning(this.path, this.message) : isError = false;

  /// Where the problem is, such as `brands.harbor.colors.primary`.
  final String path;

  /// What is wrong, in plain words.
  final String message;

  /// Whether the file can't be used until this is fixed.
  final bool isError;

  @override
  String toString() => '${isError ? 'error' : 'warning'}: $path: $message';
}

/// Thrown when a brand file can't be used. Lists every error, not only the
/// first one.
class BrandConfigException implements Exception {
  /// Creates an exception for [issues].
  const BrandConfigException(this.issues);

  /// Everything that was found, warnings included.
  final List<BrandIssue> issues;

  @override
  String toString() =>
      'BrandConfigException:\n${issues.map((i) => '  $i').join('\n')}';
}

/// The Material colour roles that `colors.light` and `colors.dark` accept.
const colorRoles = <String>{
  'primary', 'onPrimary', 'primaryContainer', 'onPrimaryContainer', //
  'secondary', 'onSecondary', 'secondaryContainer', 'onSecondaryContainer',
  'tertiary', 'onTertiary', 'tertiaryContainer', 'onTertiaryContainer',
  'error', 'onError', 'errorContainer', 'onErrorContainer',
  'surface', 'onSurface', 'onSurfaceVariant', 'surfaceContainerLowest',
  'surfaceContainerLow', 'surfaceContainer', 'surfaceContainerHigh',
  'surfaceContainerHighest', 'outline', 'outlineVariant',
};

/// Text roles and the background each one sits on.
const contrastPairs = <String, String>{
  'onPrimary': 'primary',
  'onPrimaryContainer': 'primaryContainer',
  'onSecondary': 'secondary',
  'onSecondaryContainer': 'secondaryContainer',
  'onTertiary': 'tertiary',
  'onTertiaryContainer': 'tertiaryContainer',
  'onError': 'error',
  'onErrorContainer': 'errorContainer',
  'onSurface': 'surface',
  'onSurfaceVariant': 'surface',
};

/// Parses `#RGB`, `#RRGGBB` or `#AARRGGBB` into an ARGB integer.
int? parseColor(Object? value) {
  if (value is! String || !value.startsWith('#')) return null;
  var hex = value.substring(1);
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) return null;
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  if (hex.length == 6) hex = 'FF$hex';
  return hex.length == 8 ? int.parse(hex, radix: 16) : null;
}

/// Merges [patch] over [base]. Objects merge key by key, anything else is
/// replaced, and `null` removes an inherited key.
Json deepMerge(Json base, Json patch) {
  final out = Json.of(base);
  patch.forEach((key, value) {
    final current = out[key];
    if (value == null) {
      out.remove(key);
    } else if (value is Json) {
      out[key] = deepMerge(current is Json ? current : const {}, value);
    } else {
      out[key] = value;
    }
  });
  return out;
}

/// A brand file with inheritance worked out and every value checked.
class BrandDocument {
  BrandDocument._(this.defaultBrand, this.brands, this.features, this.issues);

  /// Reads a decoded brand file. Never throws: see [issues].
  factory BrandDocument.resolve(Object? json) {
    final issues = <BrandIssue>[];
    void error(String p, String m) => issues.add(BrandIssue.error(p, m));

    if (json is! Json) {
      error(r'$', 'expected a JSON object');
      return BrandDocument._('', const {}, const {}, issues);
    }
    _unknownKeys(json, const {'defaultBrand', 'base', 'brands'}, '', issues);

    var base = const <String, Object?>{};
    final rawBase = json['base'];
    if (rawBase is Json) {
      base = rawBase;
      if (base.containsKey('extends')) {
        error('base.extends', 'only a brand can extend another brand');
      }
      checkBrand(base, 'base', issues);
    } else if (rawBase != null) {
      error('base', 'expected an object');
    }

    final raw = <String, Json>{};
    final rawBrands = json['brands'];
    if (rawBrands is Json && rawBrands.isNotEmpty) {
      rawBrands.forEach((id, value) {
        if (value is Json) {
          raw[id] = value;
          checkBrand(value, 'brands.$id', issues);
        } else {
          error('brands.$id', 'expected an object');
        }
      });
    } else {
      error('brands', 'expected an object with at least one brand');
    }

    final resolved = <String, Json>{};
    Json? resolve(String id, List<String> chain) {
      if (resolved[id] case final done?) return done;
      final own = raw[id]!;
      final parentId = own['extends'];
      var parent = base;
      if (parentId is String) {
        final path = 'brands.$id.extends';
        if (parentId == id || chain.contains(parentId)) {
          error(
            path,
            'goes in a circle: ${[...chain, id, parentId].join(' > ')}',
          );
          return null;
        }
        if (!raw.containsKey(parentId)) {
          error(
            path,
            'no brand called "$parentId"${_hint(parentId, raw.keys)}',
          );
          return null;
        }
        final up = resolve(parentId, [...chain, id]);
        if (up == null) return null;
        parent = up;
      }
      return resolved[id] = deepMerge(parent, own)..remove('extends');
    }

    for (final id in raw.keys) {
      final brand = resolve(id, const []);
      if (brand != null) checkComplete(brand, 'brands.$id', issues);
    }

    final wanted = json['defaultBrand'];
    var defaultBrand = raw.keys.firstOrNull ?? '';
    if (wanted is String && raw.containsKey(wanted)) {
      defaultBrand = wanted;
    } else if (wanted != null) {
      error(
        'defaultBrand',
        'no brand called "$wanted"${_hint('$wanted', raw.keys)}',
      );
    }

    return BrandDocument._(
      defaultBrand,
      // Keep the order of the file: brand pickers show it.
      {for (final id in raw.keys) id: ?resolved[id]},
      {
        for (final brand in [base, ...raw.values])
          if (brand['features'] case final Json f) ...f.keys,
      },
      issues,
    );
  }

  /// The id of the brand to start with.
  final String defaultBrand;

  /// Every usable brand by id, with inherited values filled in.
  final Map<String, Json> brands;

  /// Every feature name that appears anywhere in the file.
  final Set<String> features;

  /// Everything that is wrong or suspicious.
  final List<BrandIssue> issues;

  /// Whether the file can't be used.
  bool get hasErrors => issues.any((i) => i.isError);
}

/// Checks that a merged brand has the values nothing can stand in for, and
/// that explicit colour pairs are readable.
void checkComplete(Json brand, String path, List<BrandIssue> issues) {
  if (brand['name'] == null) {
    issues.add(BrandIssue.error('$path.name', 'is required'));
  }
  final colors = brand['colors'];
  if (colors is! Json || colors['primary'] == null) {
    issues.add(BrandIssue.error('$path.colors.primary', 'is required'));
  }
  if (colors is! Json) return;
  for (final mode in const ['light', 'dark']) {
    final roles = colors[mode];
    if (roles is! Json) continue;
    contrastPairs.forEach((text, background) {
      final a = parseColor(roles[text]);
      // In light mode the brand colours themselves are the backgrounds.
      final b =
          parseColor(roles[background]) ??
          (mode == 'light' ? parseColor(colors[background]) : null);
      if (a == null || b == null) return;
      final ratio = contrastRatio(a, b);
      if (ratio < 4.5) {
        issues.add(
          BrandIssue.warning(
            '$path.colors.$mode.$text',
            'is hard to read on $background '
                '(${ratio.toStringAsFixed(1)}:1, WCAG AA needs 4.5:1)',
          ),
        );
      }
    });
  }
}

/// Checks the shape of one brand block, before inheritance.
void checkBrand(Json brand, String path, List<BrandIssue> issues) {
  void error(String key, String message) =>
      issues.add(BrandIssue.error('$path.$key', message));

  Json? section(String key, [Set<String>? known]) {
    final value = brand[key];
    if (value == null) return null;
    if (value is! Json) {
      error(key, 'expected an object');
      return null;
    }
    if (known != null) _unknownKeys(value, known, '$path.$key', issues);
    return value;
  }

  void color(Object? value, String key) {
    if (value != null && parseColor(value) == null) {
      error(key, 'expected a colour like "#0F5257", got ${_show(value)}');
    }
  }

  void string(Object? value, String key) {
    if (value != null && (value is! String || value.isEmpty)) {
      error(key, 'expected text, got ${_show(value)}');
    }
  }

  // A plain value, or one per brightness: {"light": ..., "dark": ...}.
  void perMode(
    Object? value,
    String key,
    void Function(Object?, String) check,
  ) {
    if (value is Json) {
      _unknownKeys(value, const {'light', 'dark'}, '$path.$key', issues);
      if (value['light'] == null) error('$key.light', 'is required');
      check(value['light'], '$key.light');
      check(value['dark'], '$key.dark');
    } else {
      check(value, key);
    }
  }

  _unknownKeys(
    brand,
    const {
      'extends', 'name', 'tagline', 'colors', 'typography', //
      'shape', 'logos', 'features', 'values',
    },
    path,
    issues,
  );
  string(brand['extends'], 'extends');
  string(brand['name'], 'name');
  string(brand['tagline'], 'tagline');

  final colors = section('colors', const {
    'primary', 'secondary', 'tertiary', 'light', 'dark', 'custom', //
  });
  if (colors != null) {
    for (final key in const ['primary', 'secondary', 'tertiary']) {
      color(colors[key], 'colors.$key');
    }
    for (final mode in const ['light', 'dark']) {
      final roles = colors[mode];
      if (roles is Json) {
        _unknownKeys(roles, colorRoles, '$path.colors.$mode', issues);
        roles.forEach((role, v) => color(v, 'colors.$mode.$role'));
      } else if (roles != null) {
        error('colors.$mode', 'expected an object');
      }
    }
    final custom = colors['custom'];
    if (custom is Json) {
      custom.forEach((name, v) => perMode(v, 'colors.custom.$name', color));
    } else if (custom != null) {
      error('colors.custom', 'expected an object');
    }
  }

  final type = section('typography', const {
    'fontFamily', 'headingFamily', 'headingWeight', //
  });
  if (type != null) {
    string(type['fontFamily'], 'typography.fontFamily');
    string(type['headingFamily'], 'typography.headingFamily');
    final weight = type['headingWeight'];
    if (weight != null &&
        !(weight is int &&
            weight >= 100 &&
            weight <= 900 &&
            weight % 100 == 0)) {
      error(
        'typography.headingWeight',
        'expected 100, 200 ... 900, got ${_show(weight)}',
      );
    }
  }

  section('shape', const {'radius', 'buttonRadius', 'inputRadius'})?.forEach((
    key,
    v,
  ) {
    if (v != null && !(v is num && v >= 0)) {
      error('shape.$key', 'expected a number from 0 up, got ${_show(v)}');
    }
  });

  section('logos')?.forEach((name, v) => perMode(v, 'logos.$name', string));

  section('features')?.forEach((name, v) {
    if (v != null && v is! bool) {
      error('features.$name', 'expected true or false, got ${_show(v)}');
    }
  });

  section('values');
}

void _unknownKeys(
  Json map,
  Set<String> known,
  String path,
  List<BrandIssue> issues,
) {
  for (final key in map.keys) {
    // Editors use $schema, and people use _comment. Leave both alone.
    if (known.contains(key) || key.startsWith(r'$') || key.startsWith('_')) {
      continue;
    }
    issues.add(
      BrandIssue.warning(
        path.isEmpty ? key : '$path.$key',
        'is not a known key and is ignored${_hint(key, known)}',
      ),
    );
  }
}

String _show(Object? value) => value is String ? '"$value"' : '$value';

String _hint(String word, Iterable<String> options) {
  String? best;
  var bestDistance = 3;
  for (final option in options) {
    final d = _distance(word.toLowerCase(), option.toLowerCase());
    if (d < bestDistance) {
      best = option;
      bestDistance = d;
    }
  }
  return best == null ? '' : '. Did you mean "$best"?';
}

int _distance(String a, String b) {
  var row = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      next.add(
        [
          row[j] + 1,
          next[j - 1] + 1,
          row[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y),
      );
    }
    row = next;
  }
  return row.last;
}
