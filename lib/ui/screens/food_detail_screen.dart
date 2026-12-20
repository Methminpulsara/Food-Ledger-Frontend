import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/food_item.dart';
import '../../state/app_controller.dart';
import '../../utils/formatters.dart';
import '../../utils/action_feedback.dart';
import 'food_form_screen.dart';

class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.item});
  final FoodItem item;

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppController>().refreshItemDetails(widget.item);
    });
  }

  Future<void> _delete(BuildContext context, FoodItem current) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete food item?'),
        content: Text('“${current.name}” will be removed from your active inventory.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton.tonal(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<AppController>().deleteItem(current);
      if (context.mounted) Navigator.of(context).pop();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final matches = controller.items.where((value) => value.clientId == widget.item.clientId).toList();
    final current = matches.isEmpty ? widget.item : matches.first;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food item details'),
        actions: [
          IconButton(
            tooltip: current.isFavorite ? 'Remove favourite' : 'Add favourite',
            onPressed: () => runWithFeedback(context, () => controller.toggleFavorite(current)),
            icon: Icon(current.isFavorite ? Icons.favorite : Icons.favorite_border, color: current.isFavorite ? Colors.redAccent : null),
          ),
          IconButton(
            tooltip: 'Edit item',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FoodFormScreen(item: current))),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(tooltip: 'Delete item', onPressed: () => _delete(context, current), icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(19)),
                    child: Icon(Icons.restaurant_outlined, size: 30, color: theme.colorScheme.onPrimaryContainer),
                  ),
                  const SizedBox(height: 17),
                  Text(current.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(current.category, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
                  if (current.description?.isNotEmpty == true) ...[
                    const SizedBox(height: 14),
                    Text(current.description!, style: theme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Tag(label: current.isFavorite ? 'Favourite' : 'Not favourite', icon: current.isFavorite ? Icons.favorite : Icons.favorite_border),
                      _Tag(label: current.isDirty ? 'Waiting to sync' : 'Synced', icon: current.isDirty ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined),
                      if (current.syncState == 'conflict') const _Tag(label: 'Needs conflict review', icon: Icons.warning_amber_rounded),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _DetailRow(label: 'Unit price', value: formatMoney(current.price)),
                  _DetailRow(label: 'Quantity', value: '${current.quantity} ${current.unit ?? 'units'}'),
                  _DetailRow(label: 'Total value', value: formatMoney(current.totalValue)),
                  _DetailRow(label: 'Calories per unit', value: current.calories == null ? 'Not provided' : formatNumber(current.calories!)),
                  _DetailRow(label: 'Total calories', value: formatNumber(current.totalCalories)),
                  _DetailRow(label: 'Created', value: formatDateTime(current.createdAt)),
                  _DetailRow(label: 'Last updated', value: formatDateTime(current.updatedAt)),
                  _DetailRow(label: 'Record version', value: current.serverVersion.toString(), last: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _delete(context, current),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete food item'),
            style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error, padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFE8ECE9)))),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14), const SizedBox(width: 5), Text(label, style: Theme.of(context).textTheme.labelSmall)]),
      ),
    );
  }
}
