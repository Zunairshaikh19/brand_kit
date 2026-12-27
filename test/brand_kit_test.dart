import 'package:brand_kit/brand_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Map<String, Object?> file({
  Map<String, Object?> base = const {},
  Map<String, Object?>? brands,
  String? defaultBrand,
}) => {
  'defaultBrand': ?defaultBrand,
  'base': base,
  'brands':
      brands ??
      {
        'a': {
          'name': 'Alpha Bank',
          'colors': {'primary': '#0F5257'},
          'features': {'cards': true},
          'logos': {
            'full': {'light': 'l.png', 'dark': 'd.png'},
            'mark': 'm.png',
          },
          'values': {'limit': 5, 'phone': '123'},
        },
        'b': {
          'extends': 'a',
          'name': 'Beta',
          'colors': {'primary': '#FFD400'},
          'features': {'cards': false, 'loans': true},
          'logos': {'mark': null},
        },
      },
};

BrandBook book([Map<String, Object?>? json]) =>
    BrandBook.fromJson(json ?? file());

List<String> errorsOf(Map<String, Object?> json) {
  try {
    BrandBook.fromJson(json);
  } on BrandConfigException catch (e) {
    return [
      for (final i in e.issues)
        if (i.isError) '$i',
    ];
  }
  return [];
}

Map<String, Object?> one(Map<String, Object?> brand) => file(
  brands: {
    'a': {
      'name': 'A',
      'colors': {'primary': '#000'},
      ...brand,
    },
  },
);

void main() {
  group('inheritance', () {
    test('a brand overrides its parent, which overrides base', () {
      final json = file(
        base: {
          'shape': {'radius': 4, 'inputRadius': 2},
          'values': {'phone': '0', 'web': 'x'},
        },
      );
      final b = book(json)['b']!;
      expect(b.name, 'Beta');
      expect(b.value<String>('phone'), '123');
      expect(b.value<String>('web'), 'x');
      expect((b.radius, b.buttonRadius, b.inputRadius), (4.0, 4.0, 2.0));
    });

    test('null removes an inherited value', () {
      expect(book()['a']!.logo('mark'), 'm.png');
      expect(book()['b']!.logo('mark'), isNull);
    });

    test('a parent may come later in the file', () {
      final brands = file()['brands']! as Map<String, Object?>;
      final b = book(file(brands: {'b': brands['b'], 'a': brands['a']}));
      expect(b.brands.map((x) => x.id), ['b', 'a']);
      expect(b.defaultBrand.id, 'b');
      expect(b['b']!.value<int>('limit'), 5);
    });

    test('circles and unknown parents are errors', () {
      final errors = errorsOf(
        file(
          brands: {
            'a': {'extends': 'b', 'name': 'A'},
            'b': {'extends': 'a', 'name': 'B'},
            'c': {'extends': 'aa', 'name': 'C'},
          },
        ),
      );
      expect(errors, contains(contains('goes in a circle')));
      expect(errors, contains(contains('no brand called "aa"')));
    });
  });

  group('validation', () {
    test('reports every error with its path', () {
      expect(
        errorsOf(
          file(
            brands: {
              'a': {
                'colors': {
                  'primary': 'green',
                  'dark': {'surface': 7},
                },
                'typography': {'headingWeight': 650},
                'shape': {'radius': -1},
                'features': {'cards': 'yes'},
              },
            },
          ),
        ),
        [
          'error: brands.a.colors.primary: expected a colour like "#0F5257", got "green"',
          'error: brands.a.colors.dark.surface: expected a colour like "#0F5257", got 7',
          'error: brands.a.typography.headingWeight: expected 100, 200 ... 900, got 650',
          'error: brands.a.shape.radius: expected a number from 0 up, got -1',
          'error: brands.a.features.cards: expected true or false, got "yes"',
          'error: brands.a.name: is required',
        ],
      );
    });

    test('misspelled keys are warnings with a suggestion', () {
      final w = book(
        one({
          'colors': {'primary': '#000', 'secondry': '#111'},
          r'$schema': 'x',
          '_comment': 'fine',
        }),
      ).warnings;
      expect(w, hasLength(1));
      expect(
        '${w.single}',
        'warning: brands.a.colors.secondry: is not a known key and is ignored. '
            'Did you mean "secondary"?',
      );
    });

    test('bad JSON, wrong roots and bad defaults', () {
      expect(
        () => BrandBook.parse('{oops'),
        throwsA(isA<BrandConfigException>()),
      );
      expect(() => BrandBook.parse('[]'), throwsA(isA<BrandConfigException>()));
      expect(errorsOf({}), isNotEmpty);
      expect(errorsOf(file(defaultBrand: 'z')), hasLength(1));
      expect(book(file(defaultBrand: 'b')).defaultBrand.id, 'b');
    });
  });

  group('colours', () {
    test('short, long and alpha forms', () {
      final s = book(
        one({
          'colors': {
            'primary': '#0af',
            'light': {'outline': '#80112233'},
          },
        }),
      )['a']!.colorScheme(Brightness.light);
      expect(s.primary, const Color(0xFF00AAFF));
      expect(s.outline, const Color(0x80112233));
    });

    test('light mode keeps the exact brand colour with readable text', () {
      final a = book()['a']!.colorScheme(Brightness.light);
      final b = book()['b']!.colorScheme(Brightness.light);
      expect((a.primary, a.onPrimary), (const Color(0xFF0F5257), Colors.white));
      expect((b.primary, b.onPrimary), (const Color(0xFFFFD400), Colors.black));
    });

    test('overrides win, and pick new text colours', () {
      final s = book(
        one({
          'colors': {
            'primary': '#0F5257',
            'dark': {'primary': '#FFFFFF', 'surface': '#000000'},
          },
        }),
      )['a']!.colorScheme(Brightness.dark);
      expect((s.primary, s.onPrimary), (Colors.white, Colors.black));
      expect(s.surface, Colors.black);
    });

    test('generated palettes pass AA for a spread of brand colours', () {
      for (final c in const [
        '#000000', '#FFFFFF', '#FF0000', '#00FF00', '#0000FF', //
        '#FFD400', '#767676', '#808080', '#C2410C', '#9D174D',
      ]) {
        final brand = book(
          one({
            'colors': {'primary': c, 'secondary': c, 'tertiary': c},
          }),
        )['a']!;
        expect(brand.contrastIssues(), isEmpty, reason: c);
      }
    });

    test('an unreadable choice is reported', () {
      final b = book(
        one({
          'colors': {
            'primary': '#777777',
            'light': {'onPrimary': '#888888'},
          },
        }),
      );
      expect(b.warnings.single.path, 'brands.a.colors.light.onPrimary');
      expect(b['a']!.contrastIssues().single.path, 'a.light.onPrimary');
    });

    test('contrastRatio matches the WCAG extremes', () {
      expect(contrastRatio(0xFF000000, 0xFFFFFFFF), closeTo(21, .001));
      expect(contrastRatio(0xFF123456, 0xFF123456), 1);
    });
  });

  test('typography and shape reach the theme', () {
    final t = book(
      one({
        'typography': {
          'fontFamily': 'Body',
          'headingFamily': 'Head',
          'headingWeight': 800,
        },
        'shape': {'radius': 6, 'buttonRadius': 99},
      }),
    )['a']!.theme(Brightness.light);
    expect(t.textTheme.bodyMedium!.fontFamily, 'Body');
    expect(t.textTheme.headlineSmall!.fontFamily, 'Head');
    expect(t.textTheme.headlineSmall!.fontWeight, FontWeight.w800);
    expect(
      t.cardTheme.shape,
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
    expect(
      t.filledButtonTheme.style!.shape!.resolve({}),
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
    );
  });

  test('logos fall back from dark to light', () {
    final a = book()['a']!;
    expect(a.logo('full'), 'l.png');
    expect(a.logo('full', brightness: Brightness.dark), 'd.png');
    expect(a.logo('mark', brightness: Brightness.dark), 'm.png');
    expect(a.logo('nope'), isNull);
  });

  test('features and values', () {
    final a = book()['a']!;
    expect(a.features, {'cards': true, 'loans': false});
    expect(a.isEnabled('loans'), isFalse);
    expect(() => a.isEnabled('crads'), throwsAssertionError);
    expect(a.value<double>('limit'), 5.0);
    expect(a.value<String>('none', orElse: 'x'), 'x');
    expect(() => a.value<String>('none'), throwsStateError);
    expect(() => a.value<String>('limit'), throwsStateError);
  });

  group('controller', () {
    test('selects, and refuses unknown brands', () {
      var calls = 0;
      final c = BrandController(book(), initialBrand: '')
        ..addListener(() => calls++);
      expect(c.brand.id, 'a');
      c.select('b');
      c.select('b');
      expect((c.brand.id, calls), ('b', 1));
      expect(() => c.select('z'), throwsArgumentError);
      expect(
        () => BrandController(book(), initialBrand: 'z'),
        throwsArgumentError,
      );
    });

    test('a bad remote patch changes nothing', () {
      final c = BrandController(book());
      c.applyRemote({
        'colors': {'primary': '#FF0000'},
        'features': {'promo': true},
      });
      final good = c.brand;
      expect(good.isEnabled('promo'), isTrue);
      expect(
        good.colorScheme(Brightness.light).primary,
        const Color(0xFFFF0000),
      );
      for (final Map<String, Object?> bad in [
        {
          'colors': {'primary': 'red'},
        },
        {'name': null},
        {'extends': 'b'},
        {'values': 3},
        {'colors': 3},
      ]) {
        expect(
          () => c.applyRemote(bad),
          throwsA(isA<BrandConfigException>()),
          reason: '$bad',
        );
        expect(c.brand, same(good));
      }
      c.clearRemote();
      expect(c.brand, same(c.book['a']));
    });

    test('feature overrides sit on top and end with the brand', () {
      final c = BrandController(book())..overrideFeature('loans', true);
      expect(c.brand.isEnabled('loans'), isTrue);
      c.applyRemote({'tagline': 'hi'});
      expect((c.brand.isEnabled('loans'), c.brand.tagline), (true, 'hi'));
      c.overrideFeature('loans', null);
      expect(c.brand.isEnabled('loans'), isFalse);
      c
        ..overrideFeature('cards', false)
        ..select('a');
      expect(c.brand.isEnabled('cards'), isTrue);
      expect(c.featureOverrides, isEmpty);
    });
  });

  group('widgets', () {
    Widget app(BrandController c, Widget child) => BrandScope(
      controller: c,
      child: Builder(
        builder: (context) => MaterialApp(
          theme: context.brand.theme(Brightness.light),
          home: Scaffold(body: child),
        ),
      ),
    );

    testWidgets('gates and the theme follow the brand', (tester) async {
      final c = BrandController(book());
      await tester.pumpWidget(
        app(
          c,
          const FeatureGate('cards', fallback: Text('off'), child: Text('on')),
        ),
      );
      expect(find.text('on'), findsOneWidget);
      c.select('b');
      await tester.pumpAndSettle();
      expect(find.text('off'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('off'))).colorScheme.primary,
        const Color(0xFFFFD400),
      );
    });

    testWidgets('a missing logo becomes initials with a label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(BrandController(book()), const BrandLogo(variant: 'none')),
      );
      expect(find.text('AB'), findsOneWidget);
      expect(find.bySemanticsLabel('Alpha Bank'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a logo that fails to load becomes initials', (tester) async {
      await tester.pumpWidget(app(BrandController(book()), const BrandLogo()));
      await tester.pumpAndSettle();
      expect(find.text('AB'), findsOneWidget);
    });

    testWidgets('a builder draws other formats', (tester) async {
      await tester.pumpWidget(
        app(
          BrandController(book()),
          BrandLogo(builder: (_, source) => Text('svg $source')),
        ),
      );
      expect(find.text('svg l.png'), findsOneWidget);
    });

    testWidgets('custom colours blend while switching', (tester) async {
      final c = BrandController(
        book(
          file(
            brands: {
              for (final (id, color) in [('a', '#000000'), ('b', '#FFFFFF')])
                id: {
                  'name': id,
                  'colors': {
                    'primary': '#123456',
                    'custom': {'gain': color},
                  },
                },
            },
          ),
        ),
      );
      late Color seen;
      await tester.pumpWidget(
        app(
          c,
          Builder(
            builder: (context) {
              seen = context.brandColor('gain');
              return const SizedBox();
            },
          ),
        ),
      );
      expect(seen, Colors.black);
      c.select('b');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(seen, isNot(anyOf(Colors.black, Colors.white)));
      await tester.pumpAndSettle();
      expect(seen, Colors.white);
    });

    testWidgets('a missing scope explains itself', (tester) async {
      await tester.pumpWidget(Builder(builder: (c) => Text(c.brand.name)));
      expect('${tester.takeException()}', contains('No BrandScope found'));
    });
  });
}
