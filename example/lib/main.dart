import 'package:brand_kit/brand_kit.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final book = await BrandBook.load('assets/brands.json');

  // Pick the brand at build time:
  //   flutter run --dart-define=BRAND=pebble
  final controller = BrandController(
    book,
    initialBrand: const String.fromEnvironment('BRAND'),
  );
  runApp(BrandScope(controller: controller, child: const DemoApp()));
}
