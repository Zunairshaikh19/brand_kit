import 'package:brand_kit/brand_kit.dart';
import 'package:material_ui/material_ui.dart';

/// A small bank home screen. Nothing here knows which brand is running.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final text = Theme.of(context).textTheme;
    final currency = brand.value<String>('currency');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text('Good morning, Sana', style: text.headlineSmall),
        const SizedBox(height: 2),
        Text(brand.tagline ?? '', style: text.bodyMedium),
        const SizedBox(height: 20),
        _BalanceCard(currency: currency),
        const SizedBox(height: 24),
        const _Actions(),
        const SizedBox(height: 24),
        const FeatureGate('savingsPots', child: _SavingsPot()),
        Text('Recent activity', style: text.titleLarge),
        const SizedBox(height: 8),
        const _Transaction(
          icon: Icons.work_outline,
          title: 'Salary',
          when: 'Today',
          amount: 4200,
        ),
        const _Transaction(
          icon: Icons.shopping_basket_outlined,
          title: 'Corner grocer',
          when: 'Yesterday',
          amount: -86,
        ),
        const _Transaction(
          icon: Icons.bolt_outlined,
          title: 'Electricity',
          when: '24 Dec',
          amount: -140,
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.currency});

  final String currency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final limit = context.brand.value<int>('dailyLimit');
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(context.brand.radius),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: scheme.onPrimary),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Available balance'),
            const SizedBox(height: 6),
            Text(
              '$currency ${_money(12480)}',
              style: text.headlineLarge?.copyWith(color: scheme.onPrimary),
            ),
            const SizedBox(height: 18),
            Text('Daily limit $currency ${_money(limit)}'),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  static const _all = [
    ('transfers', Icons.send_outlined, 'Send'),
    ('bills', Icons.receipt_long_outlined, 'Bills'),
    ('qrPay', Icons.qr_code_scanner, 'QR pay'),
    ('chequeBook', Icons.menu_book_outlined, 'Cheques'),
    ('crypto', Icons.currency_bitcoin, 'Crypto'),
  ];

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (final (feature, icon, label) in _all)
          if (brand.isEnabled(feature))
            Expanded(
              child: Column(
                children: [
                  IconButton.filledTonal(
                    tooltip: label,
                    iconSize: 24,
                    padding: const EdgeInsets.all(16),
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(brand.radius),
                      ),
                      backgroundColor: scheme.secondaryContainer,
                      foregroundColor: scheme.onSecondaryContainer,
                    ),
                    onPressed: () {},
                    icon: Icon(icon),
                  ),
                  const SizedBox(height: 6),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
      ],
    );
  }
}

class _SavingsPot extends StatelessWidget {
  const _SavingsPot();

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.savings_outlined, color: scheme.secondary, size: 30),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Summer trip, 64%'),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: .64,
                      minHeight: 8,
                      color: scheme.secondary,
                      borderRadius: BorderRadius.circular(brand.radius),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              FilledButton(onPressed: () {}, child: const Text('Add')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Transaction extends StatelessWidget {
  const _Transaction({
    required this.icon,
    required this.title,
    required this.when,
    required this.amount,
  });

  final IconData icon;
  final String title;
  final String when;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final incoming = amount > 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(when),
      trailing: Text(
        '${incoming ? '+' : '-'}${_money(amount.abs())}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: context.brandColor(incoming ? 'moneyIn' : 'moneyOut'),
        ),
      ),
    );
  }
}

String _money(int n) =>
    '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
