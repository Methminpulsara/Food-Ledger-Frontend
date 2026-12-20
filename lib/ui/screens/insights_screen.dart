import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_controller.dart';
import '../../utils/formatters.dart';
import '../widgets/metric_card.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final summary = controller.summary;
    final categoryData = Map<String, dynamic>.from((summary['itemsByCategory'] as Map?) ?? {});
    if (categoryData.isEmpty) {
      for (final item in controller.activeItems) {
        categoryData[item.category] = (categoryData[item.category] as int? ?? 0) + 1;
      }
    }
    final entries = categoryData.entries.toList()..sort((a, b) => (b.value as num).compareTo(a.value as num));
    final total = controller.activeItems.length;
    final calories = (summary['totalCalories'] as num?)?.toInt() ?? controller.activeItems.fold<int>(0, (sum, item) => sum + item.totalCalories);
    final value = (summary['totalValue'] as num?)?.toDouble() ?? controller.activeItems.fold<double>(0, (sum, item) => sum + item.totalValue);

    return RefreshIndicator(
      onRefresh: () => controller.refreshData(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Inventory insights', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('Summary is calculated from your saved records.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.0,
            children: [
              MetricCard(title: 'Total quantity', value: formatNumber(controller.activeItems.fold<int>(0, (sum, item) => sum + item.quantity)), icon: Icons.scale_outlined),
              MetricCard(title: 'Total calories', value: formatNumber(calories), icon: Icons.local_fire_department_outlined, tint: const Color(0xFFCA6A34)),
              MetricCard(title: 'Inventory value', value: formatMoney(value), icon: Icons.account_balance_wallet_outlined, tint: const Color(0xFFB17A32)),
              MetricCard(title: 'Food records', value: formatNumber(total), icon: Icons.receipt_long_outlined, tint: const Color(0xFF397AA8)),
            ],
          ),
          const SizedBox(height: 24),
          Text('Items by category', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: entries.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: Text('Category insights will appear after you add food records.')),
                    )
                  : Column(
                      children: entries.map((entry) {
                        final count = (entry.value as num).toInt();
                        final ratio = total == 0 ? 0.0 : count / total;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 17),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600))),
                                  Text('$count ${count == 1 ? 'record' : 'records'}'),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: LinearProgressIndicator(value: ratio, minHeight: 9, backgroundColor: const Color(0xFFE8EEEA)),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('The value uses price × quantity. Calories use calories per unit × quantity. Items without a calorie value contribute zero, matching the backend summary.')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
