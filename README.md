# brand_kit

White-label Flutter apps from one JSON file. Each brand gets its own colours,
fonts, corner shapes, logos, features and settings, and your widgets never need
to know which brand is running.

![Four banking brands running from one codebase](https://raw.githubusercontent.com/Zunairshaikh19/brand_kit/main/doc/screenshots/brands_light.png)

These four screens are the same widget. Only the brand is different.

- **One file.** Shared defaults go in `base`, and a brand can `extends` another.
- **Full Material 3 themes.** Two colours are enough for light and dark mode.
- **Readable by default.** Text colours are picked to meet WCAG AA, and
  `contrastIssues()` lets a test prove it.
- **Mistakes are found early.** Every error is listed with its path, and
  misspelled keys get a suggestion. A command line check does the same in CI.
- **Changes while the app runs.** Switch brands, or apply a remote patch. A bad
  patch is refused and the app stays as it was.
- **No extra dependencies.** Only Flutter and `material_ui`.

## Get started

Add it from GitHub in your `pubspec.yaml`:

```yaml
dependencies:
  brand_kit:
    git: https://github.com/Zunairshaikh19/brand_kit.git
```

It needs Flutter 3.47 or newer.

Add `assets/brands.json`, and list it with your logos and fonts in
`pubspec.yaml`:

```json
{
  "defaultBrand": "zaytoon",
  "base": {
    "typography": { "fontFamily": "Inter" },
    "features": { "transfers": true, "crypto": false },
    "values": { "currency": "PKR" }
  },
  "brands": {
    "zaytoon": {
      "name": "Zaytoon Bank",
      "colors": { "primary": "#14532D", "secondary": "#B7791F" },
      "shape": { "radius": 10 },
      "logos": {
        "full": {
          "light": "assets/logos/zaytoon_light.png",
          "dark": "assets/logos/zaytoon_dark.png"
        }
      }
    },
    "orbit": {
      "name": "Orbit Pay",
      "colors": { "primary": "#4F46E5" },
      "features": { "crypto": true },
      "values": { "currency": "USD" }
    }
  }
}
```

Load it and wrap your app:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final book = await BrandBook.load('assets/brands.json');
  final controller = BrandController(
    book,
    initialBrand: const String.fromEnvironment('BRAND'),
  );
  runApp(BrandScope(controller: controller, child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return MaterialApp(
      title: brand.name,
      theme: brand.theme(Brightness.light),
      darkTheme: brand.theme(Brightness.dark),
      home: const HomePage(),
    );
  }
}
```

Then run any brand: `flutter run --dart-define=BRAND=orbit`

## Use it in widgets

```dart
const BrandLogo(height: 32)                        // follows light and dark mode
const FeatureGate('crypto', child: CryptoTile())   // only for brands that have it
context.brand.isEnabled('crypto')
context.brand.value<String>('currency')
context.brandColor('moneyIn')                      // from colors.custom
```

Everything else is ordinary theming: buttons, cards and text pick up the brand
from `Theme.of(context)`.

A brand without a logo gets a badge with its initials. For SVG logos, pass
`builder: (context, source) => SvgPicture.asset(source)` to `BrandLogo`.

## Dark mode

![The same brands in dark mode](https://raw.githubusercontent.com/Zunairshaikh19/brand_kit/main/doc/screenshots/brands_dark.png)

Light mode uses your brand colours exactly as written. Dark mode uses lighter
versions of them. To set a colour yourself, name any Material role under
`colors.light` or `colors.dark`.

## Change it while the app runs

```dart
final controller = BrandScope.read(context);

controller.select('orbit');

// Same shape as a brand in the file. Throws BrandConfigException if it is bad.
controller.applyRemote({
  'tagline': 'Eid offers are live',
  'colors': {'primary': '#9D174D'},
});
controller.clearRemote();

// For a debug menu.
controller.overrideFeature('crypto', true);
```

<img src="https://raw.githubusercontent.com/Zunairshaikh19/brand_kit/main/doc/screenshots/inspector.png" width="260" alt="Brand inspector with colour swatches and feature switches">

The [example app](https://github.com/Zunairshaikh19/brand_kit/tree/main/example)
has this inspector screen.

## Check the file in CI

```sh
dart run brand_kit assets/brands.json --strict
```

```
warning: brands.orbit.colors.secondry: is not a known key and is ignored. Did you mean "secondary"?
error: brands.orbit.logos.full: no file at assets/logos/orbit.png
```

To check contrast too, add a test:

```dart
for (final brand in book.brands) {
  expect(brand.contrastIssues(), isEmpty);
}
```

## Brand file reference

| Key | What it holds |
| --- | --- |
| `extends` | The id of a brand to inherit from |
| `name` | Required |
| `tagline` | Optional text |
| `colors.primary` | Required. `#RGB`, `#RRGGBB` or `#AARRGGBB` |
| `colors.secondary`, `colors.tertiary` | Optional brand colours |
| `colors.light`, `colors.dark` | Overrides for Material roles, such as `surface` |
| `colors.custom` | Your own named colours, one value or `light` and `dark` |
| `typography` | `fontFamily`, `headingFamily`, `headingWeight` |
| `shape` | `radius`, `buttonRadius`, `inputRadius` |
| `logos` | Any names. An asset path or https URL, or `light` and `dark` |
| `features` | Any names, `true` or `false` |
| `values` | Anything else your app needs |

`null` removes an inherited value.

## Good to know

- Themes use `package:material_ui`, so this needs Flutter 3.47 or later and an
  app that imports `material_ui` instead of `flutter/material.dart`.
- Fonts must be bundled with your app.
- App ids, launcher icons and native splash screens are set at build time, not
  by this package. [white_label](https://pub.dev/packages/white_label) and
  [white_label_kit](https://pub.dev/packages/white_label_kit) do that part.
- Hiding a feature is not security. Check permissions on your server too, and
  keep secrets out of the brand file.

The brands in the example are made up. Its fonts are under the SIL Open Font
License.
