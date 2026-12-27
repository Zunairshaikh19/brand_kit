import 'package:brand_kit/brand_kit.dart';
import 'package:material_ui/material_ui.dart';

/// A debug screen: what the active brand resolved to, with live switches.
class InspectorPage extends StatefulWidget {
  const InspectorPage({super.key});

  @override
  State<InspectorPage> createState() => _InspectorPageState();
}

class _InspectorPageState extends State<InspectorPage> {
  bool _campaign = false;

  @override
  Widget build(BuildContext context) {
    final controller = BrandScope.of(context);
    final brand = controller.brand;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final issues = brand.contrastIssues();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text('Colours', style: text.titleLarge),
        const SizedBox(height: 10),
        Row(
          children: [
            _Swatch('Primary', scheme.primary, scheme.onPrimary),
            _Swatch('Secondary', scheme.secondary, scheme.onSecondary),
            _Swatch(
              'Container',
              scheme.primaryContainer,
              scheme.onPrimaryContainer,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              issues.isEmpty ? Icons.check_circle_outline : Icons.error_outline,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                issues.isEmpty
                    ? 'Every text colour passes WCAG AA'
                    : '${issues.length} colours are hard to read',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Features', style: text.titleLarge),
        for (final MapEntry(:key, :value) in brand.features.entries)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(key, style: text.bodyLarge),
            subtitle: controller.featureOverrides.containsKey(key)
                ? const Text('Changed here')
                : null,
            value: value,
            onChanged: (on) => controller.overrideFeature(key, on),
          ),
        const SizedBox(height: 16),
        Text('Remote config', style: text.titleLarge),
        const SizedBox(height: 4),
        const Text(
          'Applies a patch over the bundled brand, as a server could.',
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () {
            _campaign = !_campaign;
            if (_campaign) {
              controller.applyRemote({
                'tagline': 'Eid offers are live',
                'colors': {'primary': '#9D174D'},
              });
            } else {
              controller.clearRemote();
            }
          },
          child: Text(_campaign ? 'Remove campaign' : 'Apply Eid campaign'),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.color, this.onColor);

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      height: 72,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(10),
      alignment: Alignment.bottomLeft,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(context.brand.radius.clamp(0, 16)),
      ),
      child: Text(label, style: TextStyle(color: onColor)),
    ),
  );
}
