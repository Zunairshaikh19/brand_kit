import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'brand_controller.dart';

/// Makes a [BrandController] available to the widgets below it.
///
/// Put it above `MaterialApp`.
class BrandScope extends InheritedNotifier<BrandController> {
  /// Creates a scope around [child].
  const BrandScope({
    super.key,
    required BrandController controller,
    required super.child,
  }) : super(notifier: controller);

  /// The controller above [context]. Rebuilds [context] when the brand changes.
  static BrandController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<BrandScope>();
    if (scope == null) {
      throw FlutterError(
        'No BrandScope found. Wrap your app in one:\n'
        '  runApp(BrandScope(controller: controller, child: const MyApp()));',
      );
    }
    return scope.notifier!;
  }

  /// The controller above [context], without rebuilding when the brand changes.
  ///
  /// For button callbacks and `initState`.
  static BrandController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<BrandScope>();
    if (scope == null) throw FlutterError('No BrandScope found.');
    return scope.notifier!;
  }
}

/// Short ways to reach the active brand.
extension BrandContext on BuildContext {
  /// The active brand. Rebuilds this widget when it changes.
  Brand get brand => BrandScope.of(this).brand;

  /// A colour from `colors.custom`, for the current theme.
  Color brandColor(String name) {
    final colors = Theme.of(this).extension<BrandColors>()?.colors;
    final color = colors?[name];
    if (color == null) {
      throw FlutterError(
        'No custom colour called "$name". '
        'Known colours: ${colors?.keys.join(', ') ?? 'none'}.',
      );
    }
    return color;
  }
}

/// Shows [child] only when the active brand has [feature].
class FeatureGate extends StatelessWidget {
  /// Creates a gate for [feature].
  const FeatureGate(
    this.feature, {
    super.key,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  /// The name of the feature in the brand file.
  final String feature;

  /// What to show when the feature is on.
  final Widget child;

  /// What to show when the feature is off. Nothing by default.
  final Widget fallback;

  @override
  Widget build(BuildContext context) =>
      context.brand.isEnabled(feature) ? child : fallback;
}

/// Builds a logo from [source], an asset path or URL.
typedef BrandLogoBuilder = Widget Function(BuildContext context, String source);

/// The logo of the active brand.
///
/// Picks the light or dark version to suit the theme. When the brand has no
/// such logo, or it fails to load, shows a badge with the brand's initials.
class BrandLogo extends StatelessWidget {
  /// Creates a logo that is [height] tall.
  const BrandLogo({
    super.key,
    this.variant = 'full',
    this.height = 32,
    this.brightness,
    this.builder,
  });

  /// Which logo to show: a key under `logos` in the brand file.
  final String variant;

  /// The height of the logo. The width follows from the image.
  final double height;

  /// The brightness of the background, when it differs from the theme.
  final Brightness? brightness;

  /// Draws the logo, for formats that [Image] can't read, such as SVG.
  final BrandLogoBuilder? builder;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final source = brand.logo(
      variant,
      brightness: brightness ?? Theme.of(context).brightness,
    );
    Widget badge() => _Initials(name: brand.name, size: height);

    final Widget logo;
    if (source == null) {
      logo = badge();
    } else if (builder != null) {
      logo = SizedBox(height: height, child: builder!(context, source));
    } else {
      final uri = Uri.tryParse(source);
      final ImageProvider image = uri != null && uri.isScheme('https')
          ? NetworkImage(source)
          : AssetImage(source);
      logo = Image(
        image: image,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => badge(),
      );
    }
    return Semantics(
      image: true,
      label: brand.name,
      child: ExcludeSemantics(child: logo),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(size * .28),
      ),
      child: Text(
        initials,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: size * .42,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
