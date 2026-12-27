import 'package:brand_kit/brand_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'home_page.dart';
import 'inspector_page.dart';

class DemoApp extends StatefulWidget {
  const DemoApp({super.key, this.dark = false, this.tab = 0});

  final bool dark;
  final int tab;

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  late bool _dark = widget.dark;
  late int _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return MaterialApp(
      title: brand.name,
      debugShowCheckedModeBanner: false,
      theme: brand.theme(Brightness.light),
      darkTheme: brand.theme(Brightness.dark),
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        appBar: AppBar(
          title: const BrandLogo(height: 34),
          centerTitle: false,
          actions: [
            IconButton(
              tooltip: _dark ? 'Light mode' : 'Dark mode',
              icon: Icon(
                _dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
              onPressed: () => setState(() => _dark = !_dark),
            ),
            const _BrandMenu(),
            const SizedBox(width: 8),
          ],
        ),
        body: _tab == 0 ? const HomePage() : const InspectorPage(),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune),
              label: 'Brand inspector',
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMenu extends StatelessWidget {
  const _BrandMenu();

  @override
  Widget build(BuildContext context) {
    final controller = BrandScope.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Switch brand',
      icon: const Icon(Icons.swap_horiz),
      initialValue: controller.brand.id,
      onSelected: controller.select,
      itemBuilder: (_) => [
        for (final b in controller.book.brands)
          PopupMenuItem(value: b.id, child: Text(b.name)),
      ],
    );
  }
}
