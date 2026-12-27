import 'package:brand_kit/brand_kit.dart';
import 'package:brand_kit_example/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('every brand is readable and fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final book = (await tester.runAsync(
      () => BrandBook.load('assets/brands.json'),
    ))!;
    expect(book.warnings, isEmpty);
    for (final brand in book.brands) {
      expect(brand.contrastIssues(), isEmpty);
      for (final tab in [0, 1]) {
        await tester.pumpWidget(
          BrandScope(
            key: UniqueKey(),
            controller: BrandController(book, initialBrand: brand.id),
            child: DemoApp(tab: tab),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: brand.id);
      }
    }
  });

  testWidgets('switching brand changes the features on screen', (tester) async {
    final book = (await tester.runAsync(
      () => BrandBook.load('assets/brands.json'),
    ))!;
    final controller = BrandController(book);
    await tester.pumpWidget(
      BrandScope(controller: controller, child: const DemoApp()),
    );
    expect(find.text('Cheques'), findsOneWidget);
    expect(find.text('Crypto'), findsNothing);
    controller.select('orbit');
    await tester.pumpAndSettle();
    expect(find.text('Cheques'), findsNothing);
    expect(find.text('Crypto'), findsOneWidget);
  });
}
