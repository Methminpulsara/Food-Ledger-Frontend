import 'package:flutter/material.dart';

import '../../models/food_item.dart';

class FoodItemCard extends StatelessWidget {
  const FoodItemCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onFavorite,
  });

  final FoodItem item;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(_categoryIcon(item.category), color: theme.colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text('${item.category}  ·  ${item.quantity} ${item.unit?.isNotEmpty == true ? item.unit : 'units'}',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('Rs. ${item.price.toStringAsFixed(2)}', style: theme.textTheme.labelLarge),
                        const SizedBox(width: 10),
                        if (item.isDirty)
                          Icon(Icons.cloud_upload_outlined, size: 15, color: theme.colorScheme.tertiary),
                        if (item.syncState == 'conflict')
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.warning_amber_rounded, size: 15, color: Colors.deepOrange),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: item.isFavorite ? 'Remove from favourites' : 'Add to favourites',
                onPressed: onFavorite,
                icon: Icon(item.isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: item.isFavorite ? Colors.redAccent : theme.colorScheme.onSurfaceVariant),
              ),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    final value = category.toLowerCase();
    if (value.contains('fruit')) return Icons.local_florist_outlined;
    if (value.contains('drink') || value.contains('beverage')) return Icons.local_drink_outlined;
    if (value.contains('meat') || value.contains('fish')) return Icons.set_meal_outlined;
    if (value.contains('vegetable')) return Icons.eco_outlined;
    if (value.contains('dairy')) return Icons.egg_alt_outlined;
    if (value.contains('bak')) return Icons.bakery_dining_outlined;
    return Icons.restaurant_outlined;
  }
}
