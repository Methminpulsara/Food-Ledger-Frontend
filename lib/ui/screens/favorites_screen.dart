import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_controller.dart';
import '../../utils/action_feedback.dart';
import '../widgets/food_item_card.dart';
import 'food_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final items = controller.favoriteItems;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Your saved food items', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Icon(Icons.favorite_border, size: 44),
                  const SizedBox(height: 12),
                  Text('No favourites yet', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  const Text('Tap the heart on a food item to save it here.', textAlign: TextAlign.center),
                ],
              ),
            ),
          )
        else
          ...items.map((item) => FoodItemCard(
                item: item,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FoodDetailScreen(item: item))),
                onFavorite: () => runWithFeedback(context, () => controller.toggleFavorite(item)),
              )),
      ],
    );
  }
}
