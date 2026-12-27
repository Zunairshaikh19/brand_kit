import 'package:material_ui/material_ui.dart';

import 'contrast.dart';
import 'document.dart';

/// One brand: its name, look, logos, features and settings.
///
/// Brands come from a `BrandBook` and never change. To adjust one at runtime,
/// see [merge] or `BrandController.applyRemote`.
@immutable
class Brand {
  /// Used by `BrandBook`, which has already checked [source].
  @protected
  Brand.fromSource(this.id, this.source, this.knownFeatures);

  /// The key of this brand in the file.
  final String id;

  /// The JSON for this brand, with inherited values filled in.
  final Map<String, Object?> source;

  /// Every feature name the file mentions. Used to catch typos.
  final Set<String> knownFeatures;

  /// The name to show to people.
  String get name => source['name']! as String;

  /// A short line that goes with the name, if there is one.
  String? get tagline => source['tagline'] as String?;

  /// Free-form settings, such as a support number or an API address.
  Map<String, Object?> get values => _section('values');

  /// Every known feature, and whether this brand has it.
  Map<String, bool> get features {
    final own = _section('features');
    return {for (final f in knownFeatures) f: own[f] == true};
  }

  /// The corner radius of cards, dialogs and sheets.
  double get radius => _number('radius') ?? 12;

  /// The corner radius of buttons.
  double get buttonRadius => _number('buttonRadius') ?? radius;

  /// The corner radius of text fields.
  double get inputRadius => _number('inputRadius') ?? radius;

  /// Whether this brand has [feature].
  ///
  /// A name that appears nowhere in the file is nearly always a typo, so it
  /// fails an assert in debug mode. In release mode it is simply off.
  bool isEnabled(String feature) {
    assert(
      knownFeatures.contains(feature),
      'No brand mentions a feature called "$feature". '
      'Known features: ${knownFeatures.join(', ')}.',
    );
    return _section('features')[feature] == true;
  }

  /// Reads a setting from [values], or [orElse] when it isn't set.
  ///
  /// Throws a [StateError] when the setting is missing and there is no
  /// [orElse], or when it has another type than [T].
  T value<T extends Object>(String key, {T? orElse}) {
    final v = values[key] ?? orElse;
    // JSON has one number type, so 5 is a fine double.
    if (v is int && T == double) return v.toDouble() as T;
    if (v is T) return v;
    throw StateError(
      v == null
          ? 'Brand "$id" has no value called "$key".'
          : 'Value "$key" of brand "$id" is a ${v.runtimeType}, not a $T.',
    );
  }

  /// The asset path or URL of a logo, or null when this brand has none called
  /// [name].
  ///
  /// [brightness] is that of the background the logo sits on.
  String? logo(String name, {Brightness brightness = Brightness.light}) {
    final v = _section('logos')[name];
    if (v is Map<String, Object?>) {
      return (brightness == Brightness.dark
              ? v['dark'] ?? v['light']
              : v['light'])
          as String?;
    }
    return v as String?;
  }

  /// The colours of this brand for [brightness].
  ///
  /// In light mode the brand colours are used exactly as written. In dark mode
  /// they are lightened so that they stay readable. `colors.light` and
  /// `colors.dark` override any role.
  ColorScheme colorScheme(Brightness brightness) {
    final colors = _section('colors');
    final isLight = brightness == Brightness.light;

    ColorScheme seeded(int argb) =>
        ColorScheme.fromSeed(seedColor: Color(argb), brightness: brightness);

    final primary = parseColor(colors['primary'])!;
    final base = seeded(primary);
    final roles = <String, int>{};

    void family(String name, String container, int? argb) {
      if (argb == null) return;
      final own = seeded(argb);
      final main = isLight ? argb : own.primary.toARGB32();
      final cap = name[0].toUpperCase() + name.substring(1);
      roles[name] = main;
      roles['on$cap'] = isLight ? readableOn(main) : own.onPrimary.toARGB32();
      roles[container] = own.primaryContainer.toARGB32();
      roles['on${cap}Container'] = own.onPrimaryContainer.toARGB32();
    }

    family('primary', 'primaryContainer', primary);
    family('secondary', 'secondaryContainer', parseColor(colors['secondary']));
    family('tertiary', 'tertiaryContainer', parseColor(colors['tertiary']));

    final overrides = <String, int>{
      if (colors[brightness.name] case final Map<String, Object?> own)
        for (final MapEntry(:key, :value) in own.entries)
          if (parseColor(value) case final argb? when colorRoles.contains(key))
            key: argb,
    };
    roles.addAll(overrides);
    // A new background makes the old text colour a guess, so pick it again
    // unless the file says which one to use.
    contrastPairs.forEach((text, background) {
      final changed = overrides[background];
      if (changed != null &&
          !overrides.containsKey(text) &&
          background != 'surface') {
        roles[text] = readableOn(changed);
      }
    });

    Color? c(String role) => roles[role] == null ? null : Color(roles[role]!);
    return base.copyWith(
      primary: c('primary'),
      onPrimary: c('onPrimary'),
      primaryContainer: c('primaryContainer'),
      onPrimaryContainer: c('onPrimaryContainer'),
      secondary: c('secondary'),
      onSecondary: c('onSecondary'),
      secondaryContainer: c('secondaryContainer'),
      onSecondaryContainer: c('onSecondaryContainer'),
      tertiary: c('tertiary'),
      onTertiary: c('onTertiary'),
      tertiaryContainer: c('tertiaryContainer'),
      onTertiaryContainer: c('onTertiaryContainer'),
      error: c('error'),
      onError: c('onError'),
      errorContainer: c('errorContainer'),
      onErrorContainer: c('onErrorContainer'),
      surface: c('surface'),
      onSurface: c('onSurface'),
      onSurfaceVariant: c('onSurfaceVariant'),
      surfaceContainerLowest: c('surfaceContainerLowest'),
      surfaceContainerLow: c('surfaceContainerLow'),
      surfaceContainer: c('surfaceContainer'),
      surfaceContainerHigh: c('surfaceContainerHigh'),
      surfaceContainerHighest: c('surfaceContainerHighest'),
      outline: c('outline'),
      outlineVariant: c('outlineVariant'),
      surfaceTint: c('primary'),
    );
  }

  late final ThemeData _light = _buildTheme(Brightness.light);
  late final ThemeData _dark = _buildTheme(Brightness.dark);

  /// A complete Material 3 theme for this brand. Built once, then reused.
  ThemeData theme(Brightness brightness) =>
      brightness == Brightness.light ? _light : _dark;

  /// Text and background pairs of this brand that miss WCAG AA (4.5:1).
  ///
  /// Expect this to be empty in a test, so that a new brand colour can't make
  /// the app unreadable.
  List<BrandIssue> contrastIssues() {
    final issues = <BrandIssue>[];
    for (final brightness in Brightness.values.reversed) {
      final roles = _pairColors(colorScheme(brightness));
      contrastPairs.forEach((text, background) {
        final ratio = contrastRatio(
          roles[text]!.toARGB32(),
          roles[background]!.toARGB32(),
        );
        if (ratio < 4.5) {
          issues.add(
            BrandIssue.warning(
              '$id.${brightness.name}.$text',
              'is hard to read on $background '
                  '(${ratio.toStringAsFixed(1)}:1, WCAG AA needs 4.5:1)',
            ),
          );
        }
      });
    }
    return issues;
  }

  /// A copy of this brand with [patch] merged over it.
  ///
  /// [patch] has the same shape as a brand in the file. Throws a
  /// [BrandConfigException] when the result would not be valid.
  Brand merge(Map<String, Object?> patch) {
    final issues = <BrandIssue>[];
    if (patch.containsKey('extends')) {
      issues.add(const BrandIssue.error('patch.extends', "can't be patched"));
    }
    checkBrand(patch, 'patch', issues);
    final merged = deepMerge(source, patch);
    if (!issues.any((i) => i.isError)) checkComplete(merged, id, issues);
    if (issues.any((i) => i.isError)) throw BrandConfigException(issues);
    return Brand.fromSource(id, merged, {
      ...knownFeatures,
      if (patch['features'] case final Map<String, Object?> f) ...f.keys,
    });
  }

  Map<String, Object?> _section(String key) =>
      source[key] as Map<String, Object?>? ?? const {};

  double? _number(String key) => (_section('shape')[key] as num?)?.toDouble();

  ThemeData _buildTheme(Brightness brightness) {
    final scheme = colorScheme(brightness);
    final type = _section('typography');
    final body = type['fontFamily'] as String?;
    final heading = type['headingFamily'] as String? ?? body;
    final weight = type['headingWeight'] as int?;

    final base = ThemeData(colorScheme: scheme, fontFamily: body);
    TextStyle? h(TextStyle? style) => style?.copyWith(
      fontFamily: heading,
      fontWeight: weight == null ? null : FontWeight.values[weight ~/ 100 - 1],
    );
    final t = base.textTheme;
    final text = t.copyWith(
      displayLarge: h(t.displayLarge),
      displayMedium: h(t.displayMedium),
      displaySmall: h(t.displaySmall),
      headlineLarge: h(t.headlineLarge),
      headlineMedium: h(t.headlineMedium),
      headlineSmall: h(t.headlineSmall),
      titleLarge: h(t.titleLarge),
    );

    RoundedRectangleBorder rounded(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    final buttons = ButtonStyle(
      shape: WidgetStatePropertyAll(rounded(buttonRadius)),
    );

    return base.copyWith(
      textTheme: text,
      filledButtonTheme: FilledButtonThemeData(style: buttons),
      elevatedButtonTheme: ElevatedButtonThemeData(style: buttons),
      outlinedButtonTheme: OutlinedButtonThemeData(style: buttons),
      textButtonTheme: TextButtonThemeData(style: buttons),
      cardTheme: base.cardTheme.copyWith(shape: rounded(radius)),
      dialogTheme: base.dialogTheme.copyWith(shape: rounded(radius)),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
        ),
      ),
      extensions: [BrandColors(_customColors(brightness))],
    );
  }

  Map<String, Color> _customColors(Brightness brightness) {
    final custom =
        _section('colors')['custom'] as Map<String, Object?>? ?? const {};
    return {
      for (final MapEntry(:key, :value) in custom.entries)
        key: Color(
          parseColor(
            value is Map<String, Object?>
                ? value[brightness.name] ?? value['light']
                : value,
          )!,
        ),
    };
  }

  static Map<String, Color> _pairColors(ColorScheme s) => {
    'primary': s.primary,
    'onPrimary': s.onPrimary,
    'primaryContainer': s.primaryContainer,
    'onPrimaryContainer': s.onPrimaryContainer,
    'secondary': s.secondary,
    'onSecondary': s.onSecondary,
    'secondaryContainer': s.secondaryContainer,
    'onSecondaryContainer': s.onSecondaryContainer,
    'tertiary': s.tertiary,
    'onTertiary': s.onTertiary,
    'tertiaryContainer': s.tertiaryContainer,
    'onTertiaryContainer': s.onTertiaryContainer,
    'error': s.error,
    'onError': s.onError,
    'errorContainer': s.errorContainer,
    'onErrorContainer': s.onErrorContainer,
    'surface': s.surface,
    'onSurface': s.onSurface,
    'onSurfaceVariant': s.onSurfaceVariant,
  };
}

/// The colours under `colors.custom`, for roles Material doesn't have, such as
/// money in and money out.
///
/// Read one with `context.brandColor('moneyIn')`.
@immutable
class BrandColors extends ThemeExtension<BrandColors> {
  /// Creates a set of named colours.
  const BrandColors(this.colors);

  /// The colours by name.
  final Map<String, Color> colors;

  @override
  BrandColors copyWith({Map<String, Color>? colors}) =>
      BrandColors(colors ?? this.colors);

  @override
  BrandColors lerp(BrandColors? other, double t) {
    if (other == null) return this;
    return BrandColors({
      for (final name in {...colors.keys, ...other.colors.keys})
        name: Color.lerp(
          colors[name] ?? other.colors[name],
          other.colors[name] ?? colors[name],
          t,
        )!,
    });
  }
}
