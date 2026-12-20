import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_controller.dart';
import '../../utils/action_feedback.dart';
import '../../utils/formatters.dart';
import '../widgets/food_item_card.dart';
import '../widgets/metric_card.dart';
import 'food_detail_screen.dart';
import 'food_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final summary = controller.summary;
    final name = controller.session?.fullName.trim().split(' ').first ?? 'there';
    return RefreshIndicator(
      onRefresh: () => controller.refreshData(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          Text('Hello, $name 👋', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Here is your food inventory at a glance.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FoodFormScreen())),
              icon: const Icon(Icons.add),
              label: const Text('Add food item'),
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.0,
            children: [
              MetricCard(title: 'Food items', value: formatNumber((summary['totalItems'] as num?) ?? controller.activeItems.length), icon: Icons.inventory_2_outlined),
              MetricCard(title: 'Favourites', value: formatNumber((summary['favoriteItems'] as num?) ?? controller.favoriteItems.length), icon: Icons.favorite_border, tint: const Color(0xFFD45A68)),
              MetricCard(title: 'Categories', value: formatNumber((summary['totalCategories'] as num?) ?? controller.categories.length), icon: Icons.category_outlined, tint: const Color(0xFF397AA8)),
              MetricCard(title: 'Inventory value', value: formatMoney((summary['totalValue'] as num?) ?? controller.activeItems.fold<double>(0, (sum, item) => sum + item.totalValue)), icon: Icons.payments_outlined, tint: const Color(0xFFB17A32)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recently updated', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FoodFormScreen())), child: const Text('Add new')),
            ],
          ),
          const SizedBox(height: 10),
          if (controller.recentItems.isEmpty)
            const _EmptyPanel(icon: Icons.inventory_2_outlined, title: 'No food items yet', message: 'Add your first item to start building your food inventory.')
          else
            ...controller.recentItems.map((item) => FoodItemCard(
                  item: item,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FoodDetailScreen(item: item))),
                  onFavorite: () => runWithFeedback(context, () => controller.toggleFavorite(item)),
                )),
        ],
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 42, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
